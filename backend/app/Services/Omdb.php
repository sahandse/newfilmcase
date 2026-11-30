<?php

namespace App\Services;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\ValidationException;

class Omdb
{
    public function title(string $id, ?int $season = null): array
    {
        abort_unless(config('filmcase.omdb_key'), 503, 'کلید OMDb در سرور تنظیم نشده است.');

        return Cache::remember('omdb:'.$id.':'.$season, 3600, function () use ($id, $season) {
            try { $data = Http::timeout(20)->retry(2, 300)->get('https://www.omdbapi.com/', array_filter(['apikey' => config('filmcase.omdb_key'), 'i' => $id, 'plot' => 'full', 'r' => 'json', 'Season' => $season], fn ($v) => $v !== null))->throw()->json(); } catch (\Illuminate\Http\Client\ConnectionException|\Illuminate\Http\Client\RequestException $e) { abort(502, 'ارتباط با OMDb انجام نشد؛ کلید و سهمیه را بررسی کنید.'); }
            if (($data['Response'] ?? 'False') !== 'True') {
                throw ValidationException::withMessages(['imdb_id' => 'اطلاعات IMDb پیدا نشد یا سهمیهٔ OMDb تمام شده است.']);
            }

            return $data;
        });
    }
}
