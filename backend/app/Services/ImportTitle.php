<?php

namespace App\Services;

use App\Models\Episode;
use App\Models\Title;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class ImportTitle
{
    public function __construct(private Omdb $omdb, private Upera $upera) {}

    public function run(string $imdb, bool $traffic = true): Title
    {
        $omdb = $this->omdb->title($imdb);
        $data = $this->upera->find($imdb, $traffic);
        $matches = data_get($data, 'all_titles.data', []);
        $type = ($omdb['Type'] ?? 'movie') === 'series' ? 'series' : 'movie';
        $row = collect($matches)->first(fn ($m) => ($m['imdb'] ?? null) === $imdb && ($m['type'] ?? '') === $type);
        abort_unless($row, 422, 'برای این IMDb محتوای متناظر در Upera پیدا نشد؛ چیزی وارد نشد.');
        $detail = $this->upera->details((string) $row['id'], $type);
        $meta = array_merge($row, $detail[$type] ?? []);
        abort_if(in_array((string) ($meta['owner'] ?? ''), config('filmcase.blocked_owners'), true), 403, 'صاحب این محتوا در تنظیمات ناشر محدود شده است.');
        $cdn = $detail['cdn'] ?? $data['cdn'] ?? [];
        $image = fn ($key) => ! empty($meta[$key]) ? ($cdn[$key] ?? $cdn['lg_'.$key] ?? '').$meta[$key] : null;

        return DB::transaction(function () use ($imdb, $omdb, $meta, $type, $detail, $image) {
            $title = Title::firstOrNew(['imdb_id' => $imdb]);
            $title->id ??= (string) Str::uuid();
            $title->fill(['upera_id' => (string) $meta['id'], 'owner' => (string) ($meta['owner'] ?? ''), 'title' => $meta['name_fa'] ?: $omdb['Title'], 'original_title' => $omdb['Title'], 'type' => $type, 'synopsis' => $meta['overview_fa'] ?? $omdb['Plot'], 'genre' => $meta['genre_fa'] ?? $meta['genre'] ?? $omdb['Genre'], 'year' => (int) ($meta['year'] ?? substr($omdb['Year'], 0, 4)), 'rating' => is_numeric($omdb['imdbRating'] ?? null) ? (float) $omdb['imdbRating'] : 0, 'poster_url' => $image('poster') ?: ($omdb['Poster'] === 'N/A' ? null : $omdb['Poster']), 'backdrop_url' => $image('backdrop'), 'traffic' => (bool) ($meta['traffic'] ?? false), 'omdb' => $omdb, 'upera' => $detail, 'revision' => ($title->exists ? $title->revision : 0) + 1]);
            $title->save();
            if ($type === 'series') {
                $episodes = $detail['episodes'] ?? data_get($detail, 'series.episodes', []);
                // Some contracts group episodes in seasons. Flatten only documented episode records.
                $flat = [];
                $walk = function ($items) use (&$walk, &$flat) {
                    foreach ($items as $e) {
                        if (! is_array($e)) {
                            continue;
                        }if (isset($e['episode_number'],$e['id'])) {
                            $flat[] = $e;
                        } else {
                            $walk($e);
                        }
                    }
                };
                $walk($episodes);
                foreach ($flat as $e) {
                    Episode::updateOrCreate(['upera_id' => (string) $e['id']], ['id' => Episode::where('upera_id', (string) $e['id'])->value('id') ?? (string) Str::uuid(), 'title_id' => $title->id, 'owner' => (string) ($e['owner'] ?? $title->owner), 'traffic' => (bool) ($e['traffic'] ?? $title->traffic), 'season' => (int) ($e['season_number'] ?? 1), 'number' => (int) $e['episode_number'], 'title' => $e['name_fa'] ?? $e['name'] ?? 'قسمت', 'minutes' => (int) round(($e['runtime'] ?? 0) / 60), 'metadata' => $e]);
                }
            }

            return $title->load('episodes');
        });
    }
}
