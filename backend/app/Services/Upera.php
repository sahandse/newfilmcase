<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;

class Upera
{
    private function request(string $method, string $path, array $data = []): array
    {
        $base = rtrim(config('filmcase.upera_url'), '/');
        abort_unless(str_starts_with($base, 'https://'), 503, 'نشانی امن Upera تنظیم نشده است.');
        // Only server-owned paths are used. Credentials never travel to the app.
        try { $response = Http::timeout(25)->retry(2, 300)->send($method, $base.'/'.$path, ['query' => $data])->throw()->json(); } catch (\Illuminate\Http\Client\ConnectionException|\Illuminate\Http\Client\RequestException $e) { abort(502, 'ارتباط با Upera انجام نشد؛ تنظیمات ناشر را بررسی کنید.'); }
        abort_unless(is_array($response) && ($response['status'] ?? '') === 'success', 502, 'دریافت پاسخ معتبر از Upera انجام نشد.');

        return $response['data'] ?? [];
    }

    public function find(string $imdb, bool $traffic = true): array
    {
        return $this->request('GET', 'get/getAllTitles', ['imdb' => $imdb, 'traffic' => (int) $traffic, 'sort_by' => 'updated_at']);
    }

    public function details(string $id, string $type): array
    {
        return $this->request('GET', 'ghost/get/'.($type === 'series' ? 'series/' : 'movie/').rawurlencode($id), ['affiliate' => 1]);
    }

    public function fresh(int $hours = 24): array
    {
        return $this->request('GET', 'get/getNewTitles', ['traffic' => 1, 'limitbyhour' => $hours, 'sort_by' => 'updated_at']);
    }

    public function links(string $id, string $type, bool $traffic, ?string $phone = null): array
    {
        abort_unless(config('filmcase.upera_ref'), 503, 'شناسهٔ ناشر Upera تنظیم نشده است.');
        if (! $traffic) {
            abort_unless($phone && config('filmcase.upera_token'), 403, 'این محتوا به خرید معتبر و ورود پیامکی نیاز دارد.');
        }
        $data = $traffic ? $this->request('POST', 'ghost/get/getaffiliatelinks', ['id' => $id, 'type' => $type, 'traffic' => 1, 'ref' => config('filmcase.upera_ref'), 'token' => config('filmcase.upera_token')]) : $this->request('POST', 'ghost/GetLink', ['id' => $id, 'type' => $type, 'mobile' => $phone, 'token' => config('filmcase.upera_token')]);

        return $this->normalizeLinks($data);
    }

    public function normalizeLinks(array $data): array
    {
        $stream = [];
        $download = [];
        $walk = function ($node, $label = '', $mode = '') use (&$walk, &$stream, &$download) {
            if (! is_array($node)) {
                return;
            }
            $quality = (string) ($node['quality'] ?? $node['label'] ?? $label);
            foreach ($node as $key => $value) {
                $next = str_contains(strtolower((string) $key), 'download') ? 'download' : (preg_match('/stream|play|hls/i', (string) $key) ? 'stream' : $mode);
                if (is_array($value)) {
                    $walk($value, is_numeric($key) ? $quality : (string) $key, $next);

                    continue;
                }
                if (is_string($value) && str_starts_with($value, 'https://') && filter_var($value, FILTER_VALIDATE_URL)) {
                    if ($next === 'download') {
                        $download[$quality ?: 'دانلود'] = $value;
                    } elseif ($next === 'stream' || preg_match('/\.(m3u8|mp4)(\?|$)/i', $value)) {
                        $stream[$quality ?: 'پخش'] = $value;
                    }
                }
            }
        };
        $walk($data);
        abort_if(! $stream && ! $download,502,'ساختار لینک Upera قابل تشخیص نیست؛ پاسخ را با قرارداد حساب بررسی کنید.');

        return ['sources' => $stream, 'downloads' => $download];
    }
}
