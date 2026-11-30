<?php

namespace App\Http\Controllers;

use App\Models\Editorial;
use App\Models\Title;
use App\Services\ImportTitle;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AdminController
{
    public function index(Request $r)
    {
        return view('admin.dashboard', [
            'titles' => Title::latest()->get(),
            'entries' => Editorial::where('status', '!=', 'deleted')->orderByDesc('event_date')->limit(300)->get(),
            'editing' => $r->query('edit') ? Title::findOrFail($r->query('edit')) : null,
            'editEntry' => $r->query('entry') ? Editorial::findOrFail($r->query('entry')) : null,
        ]);
    }

    public function import(Request $r, ImportTitle $importer)
    {
        $v = $r->validate(['imdb_id' => ['required', 'regex:/^tt\d{7,10}$/'], 'traffic' => 'required|boolean']);
        try {
            $title = $importer->run($v['imdb_id'], (bool) $v['traffic']);
        } catch (\Throwable $e) {
            \Illuminate\Support\Facades\Log::warning('provider_import_failed', ['exception' => class_basename($e)]);

            return back()->withErrors(['import' => 'واردسازی انجام نشد. کلیدها، سهمیه و تطبیق شناسه در هر دو سرویس را بررسی کنید.']);
        }

        return redirect('/admin?edit='.$title->id)->with('status', 'اطلاعات هر دو سرویس دریافت شد؛ عنوان فارسی و وضعیت انتشار را بررسی کنید.');
    }

    public function createTitle(Request $r)
    {
        $data = $r->validate([
            'title' => 'required|string|max:255',
            'type' => 'nullable|in:movie,series',
            'synopsis' => 'nullable|string|max:10000',
            'genre' => 'nullable|string|max:255',
            'year' => 'nullable|integer',
            'trailer_url' => 'nullable|url|max:2000',
            'poster_url' => 'nullable|string|max:2000',
            'status' => 'required|in:draft,published',
            'poster_file' => 'nullable|image|max:10240',
        ]);

        if ($r->hasFile('poster_file')) {
            $file = $r->file('poster_file');
            $dir = public_path('uploads/posters');
            if (!file_exists($dir)) {
                mkdir($dir, 0755, true);
            }
            $fileName = 'poster_' . Str::random(12) . '.' . $file->getClientOriginalExtension();
            $file->move($dir, $fileName);
            $data['poster_url'] = '/uploads/posters/' . $fileName;
        }
        unset($data['poster_file']);
        $data['has_dubbed'] = $r->boolean('has_dubbed');
        $data['has_subtitle'] = $r->boolean('has_subtitle');
        $data['id'] = (string) Str::uuid();

        Title::create($data);

        return redirect('/admin')->with('status', 'اثر جدید با موفقیت ذخیره و بارگذاری شد.');
    }

    public function saveTitle(Request $r, string $id)
    {
        $data = $r->validate([
            'title' => 'required|string|max:255',
            'type' => 'nullable|in:movie,series',
            'synopsis' => 'nullable|string|max:10000',
            'genre' => 'nullable|string|max:255',
            'year' => 'nullable|integer',
            'trailer_url' => 'nullable|url|max:2000',
            'poster_url' => 'nullable|string|max:2000',
            'status' => 'required|in:draft,published',
            'revision' => 'required|integer',
            'poster_file' => 'nullable|image|max:10240',
        ]);

        if ($r->hasFile('poster_file')) {
            $file = $r->file('poster_file');
            $dir = public_path('uploads/posters');
            if (!file_exists($dir)) {
                mkdir($dir, 0755, true);
            }
            $fileName = 'poster_' . Str::random(12) . '.' . $file->getClientOriginalExtension();
            $file->move($dir, $fileName);
            $data['poster_url'] = '/uploads/posters/' . $fileName;
        }
        unset($data['poster_file']);
        $data['has_dubbed'] = $r->boolean('has_dubbed');
        $data['has_subtitle'] = $r->boolean('has_subtitle');

        $revision = $data['revision'];
        unset($data['revision']);
        $count = Title::where('id', $id)->where('revision', $revision)->update([...$data, 'revision' => DB::raw('revision+1'), 'updated_at' => now()]);
        abort_unless($count, 409, 'این اثر تغییر کرده است؛ صفحه را تازه کنید.');

        return redirect('/admin')->with('status', 'اثر ذخیره شد؛ وب و اندروید از همین کاتالوگ می‌خوانند.');
    }

    public function deleteTitle(Request $r, string $id)
    {
        $r->validate(['revision' => 'required|integer']);
        abort_unless(Title::where('id', $id)->where('revision', $r->integer('revision'))->delete(), 409);

        return back()->with('status', 'اثر حذف شد.');
    }

    public function saveEntry(Request $r)
    {
        $data = $r->validate([
            'id' => 'nullable|string|max:100',
            'kind' => 'required|in:news,calendar,boxoffice',
            'title' => 'required|string|max:600',
            'summary' => 'nullable|string|max:10000',
            'source_url' => 'required|url:https|max:2000',
            'image_url' => 'nullable|url:https|max:2000',
            'event_date' => 'required|date_format:Y-m-d',
            'region' => 'nullable|string|max:255',
            'rank_no' => 'nullable|integer|min:1|max:100',
            'gross_usd' => 'nullable|integer|min:0',
            'status' => 'required|in:draft,published',
            'revision' => 'nullable|integer',
        ]);
        $id = $data['id'] ?? (string) Str::uuid();
        $revision = (int) ($data['revision'] ?? 0);
        unset($data['id'], $data['revision']);
        if ($r->filled('id')) {
            abort_unless(Editorial::where('id', $id)->where('revision', $revision)->update([...$data, 'manual' => true, 'revision' => DB::raw('revision+1'), 'updated_at' => now()]), 409);
        } else {
            Editorial::create([...$data, 'id' => $id, 'manual' => true]);
        }

        return redirect('/admin#editorial')->with('status', 'محتوا در پایگاه داده ذخیره شد.');
    }

    public function deleteEntry(Request $r, string $id)
    {
        $r->validate(['revision' => 'required|integer']);
        abort_unless(Editorial::where('id', $id)->where('revision', $r->integer('revision'))->delete(), 409);

        return back()->with('status', 'محتوا حذف شد.');
    }
}
