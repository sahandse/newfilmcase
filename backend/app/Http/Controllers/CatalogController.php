<?php

namespace App\Http\Controllers;

use App\Models\Editorial;
use App\Models\Title;
use App\Models\User;
use App\Services\Upera;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class CatalogController
{
    public function index(Request $r)
    {
        return ['items' => Title::where('status', 'published')->when($r->query('q'), fn ($q, $s) => $q->where('title', 'like', '%'.mb_substr($s, 0, 80).'%'))->with('episodes')->latest()->limit(200)->get()];
    }

    public function show(string $id)
    {
        return ['item' => Title::where('status', 'published')->with('episodes')->findOrFail($id)];
    }

    public function feed()
    {
        return ['items' => Editorial::where('status', 'published')->orderByDesc('event_date')->limit(500)->get(), 'sources' => []];
    }

    public function playback(Request $r, Upera $upera, string $id)
    {
        $title = Title::where('status', 'published')->findOrFail($id);
        $episode = null;
        if ($r->filled('episode_id')) {
            $episode = $title->episodes()->where('id', $r->input('episode_id'))->firstOrFail();
        }
        abort_if($title->type === 'series' && ! $episode, 422, 'قسمت را انتخاب کنید.');
        $item = $episode ?? $title;
        abort_if(in_array((string) $item->owner, config('filmcase.blocked_owners'), true), 403, 'این محتوا قابل ارائه نیست.');
        $phone = null;
        if (! $item->traffic) {
            $session = DB::table('api_tokens')->where('hash', hash('sha256', $r->bearerToken() ?? ''))->where('expires_at', '>', now())->first();
            $phone = $session ? User::find($session->user_id)?->phone : null;
        }

        return response()->json($upera->links($item->upera_id, $episode ? 'episode' : 'movie', $item->traffic, $phone))->header('Cache-Control','no-store');
    }
}
