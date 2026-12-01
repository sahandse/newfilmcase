<?php
declare(strict_types=1);

namespace Filmcase;

final class CinemaFeed {
    public function __construct(
        private Database $db,
        private ?Omdb $omdb = null,
        private ?\Closure $fetcher = null
    ) {}

    private function curl(string $url): string {
        if ($this->fetcher !== null) return ($this->fetcher)($url);
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_FOLLOWLOCATION => true,
            CURLOPT_TIMEOUT => 15,
            CURLOPT_CONNECTTIMEOUT => 8,
            CURLOPT_USERAGENT => 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
            CURLOPT_HTTPHEADER => ['Accept-Language: en-US,en;q=0.9']
        ]);
        $res = curl_exec($ch);
        $code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);
        if ($code !== 200 || !$res) {
            throw new \RuntimeException("ارتباط با سرویس ناموفق بود (HTTP $code)");
        }
        return $res;
    }

    public function boxOffice(bool $fresh = false): array {
        $cacheKey = 'cinema:boxoffice';
        if (!$fresh) {
            $cached = $this->db->run('SELECT payload, expires_at FROM cache WHERE cache_key=?', [$cacheKey])->fetch();
            if ($cached && (int)$cached['expires_at'] > time()) {
                return decode($cached['payload']);
            }
        }

        try {
            $html = $this->curl('https://www.boxofficemojo.com/weekend/');
            $dom = new \DOMDocument();
            @$dom->loadHTML($html);
            $xpath = new \DOMXPath($dom);
            $rows = $xpath->query('//div[@id="table"]//table//tr');
            $activeUrl = null;
            $weekendLabel = 'آخر هفته اخیر';

            for ($i = 1; $i < $rows->length; $i++) {
                $cols = $xpath->query('./td', $rows->item($i));
                if ($cols->length >= 3 && str_contains(trim($cols->item(1)->textContent), '$')) {
                    $link = $xpath->query('.//a', $cols->item(0))->item(0);
                    if ($link) {
                        $activeUrl = 'https://www.boxofficemojo.com' . $link->getAttribute('href');
                        $weekendLabel = trim($cols->item(0)->textContent);
                        break;
                    }
                }
            }

            if (!$activeUrl) {
                throw new \RuntimeException('صفحه فعال باکس آفیس پیدا نشد.');
            }

            $detailHtml = $this->curl($activeUrl);
            $dDom = new \DOMDocument();
            @$dDom->loadHTML($detailHtml);
            $dXpath = new \DOMXPath($dDom);
            $dRows = $dXpath->query('//div[@id="table"]//table//tr');
            $items = [];

            for ($i = 1; $i < min(16, $dRows->length); $i++) {
                $cols = $dXpath->query('./td', $dRows->item($i));
                if ($cols->length >= 10) {
                    $rank = (int)trim($cols->item(0)->textContent);
                    $titleNode = $dXpath->query('.//a', $cols->item(2))->item(0);
                    $title = $titleNode ? trim($titleNode->textContent) : trim($cols->item(2)->textContent);
                    $gross = trim($cols->item(3)->textContent);
                    $change = trim($cols->item(4)->textContent);
                    $theaters = trim($cols->item(6)->textContent);
                    $totalGross = trim($cols->item(8)->textContent);
                    $weeks = trim($cols->item(9)->textContent);
                    $distributor = $cols->length >= 11 ? trim($cols->item(10)->textContent) : '';

                    // Match with local Filmcase catalog
                    $local = $this->db->run(
                        'SELECT id, imdb_id, title, title_fa, year, payload FROM titles WHERE published=1 AND (LOWER(title)=LOWER(?) OR title_fa LIKE ?) AND kind IN ("movie","series") LIMIT 1',
                        [$title, "%$title%"]
                    )->fetch();

                    $lp = $local ? decode($local['payload']) : [];
                    $poster = $lp['poster'] ?? ($lp['omdb']['fields']['Poster'] ?? null);
                    $rating = $lp['omdb']['fields']['imdbRating'] ?? ($lp['upera']['rate'] ?? null);
                    $imdbId = $local['imdb_id'] ?? ($lp['omdb']['fields']['imdbID'] ?? null);

                    // Fetch poster/imdbID from OMDb if available and not in local DB
                    if (!$poster && $this->omdb && $rank <= 10) {
                        try {
                            $omdbRes = $this->omdb->lookup(['t' => $title]);
                            $poster = $omdbRes['fields']['Poster'] ?? null;
                            $imdbId = $omdbRes['fields']['imdbID'] ?? null;
                            if (!$rating) $rating = $omdbRes['fields']['imdbRating'] ?? null;
                        } catch (\Throwable) {}
                    }

                    $items[] = [
                        'rank' => $rank,
                        'title' => $title,
                        'title_fa' => $local ? (string)$local['title_fa'] : '',
                        'weekend_gross' => $gross,
                        'gross_change' => $change,
                        'theaters' => $theaters,
                        'total_gross' => $totalGross,
                        'weeks' => $weeks,
                        'distributor' => $distributor,
                        'local_id' => $local ? (int)$local['id'] : null,
                        'imdb_id' => $imdbId,
                        'poster' => $poster,
                        'rating' => $rating
                    ];
                }
            }

            $result = [
                'ok' => true,
                'weekend_label' => $weekendLabel,
                'source' => 'IMDb & Box Office Mojo',
                'updated_at' => gmdate(DATE_ATOM),
                'items' => $items
            ];

            $this->db->run('DELETE FROM cache WHERE cache_key=?', [$cacheKey]);
            $this->db->run('INSERT INTO cache(cache_key,payload,expires_at) VALUES(?,?,?)', [
                $cacheKey,
                json($result),
                time() + 86400
            ]);

            return $result;
        } catch (\Throwable $e) {
            // Return cached or fallback
            $cached = $this->db->run('SELECT payload FROM cache WHERE cache_key=?', [$cacheKey])->fetch();
            if ($cached) return decode($cached['payload']);
            return [
                'ok' => false,
                'error' => $e->getMessage(),
                'weekend_label' => 'اطلاعات در دسترس نیست',
                'items' => []
            ];
        }
    }

    public function calendar(bool $fresh = false): array {
        $cacheKey = 'cinema:calendar';
        if (!$fresh) {
            $cached = $this->db->run('SELECT payload, expires_at FROM cache WHERE cache_key=?', [$cacheKey])->fetch();
            if ($cached && (int)$cached['expires_at'] > time()) {
                return decode($cached['payload']);
            }
        }

        try {
            $html = $this->curl('https://www.boxofficemojo.com/calendar/');
            $dom = new \DOMDocument();
            @$dom->loadHTML($html);
            $xpath = new \DOMXPath($dom);
            $rows = $xpath->query('//div[@id="table"]//table//tr');
            $groups = [];
            $currentDate = 'به‌زودی';

            for ($i = 0; $i < min(60, $rows->length); $i++) {
                $row = $rows->item($i);
                $groupHeader = $xpath->query('.//span[contains(@class,"mojo-group-label-text")]', $row)->item(0);
                if ($groupHeader) {
                    $currentDate = trim($groupHeader->textContent);
                    continue;
                }
                $cols = $xpath->query('./td', $row);
                if ($cols->length >= 1) {
                    $imgNode = $xpath->query('.//img', $cols->item(0))->item(0);
                    $poster = $imgNode ? ($imgNode->getAttribute('data-a-hires') ?: $imgNode->getAttribute('src')) : '';
                    $titleNode = $xpath->query('.//h3', $cols->item(0))->item(0);
                    $title = $titleNode ? trim($titleNode->textContent) : '';
                    if (!$title) continue;

                    $genreNode = $xpath->query('.//div[contains(@class,"mojo-schedule-genres")]', $cols->item(0))->item(0);
                    $genre = $genreNode ? preg_replace('/\s+/', ' ', trim(str_replace('·', ',', $genreNode->textContent))) : '';

                    $proLink = $xpath->query('.//a[contains(@href,"pro.imdb.com/title/")]', $cols->item(0))->item(0);
                    $imdbId = '';
                    if ($proLink && preg_match('/(tt\d{7,10})/', $proLink->getAttribute('href'), $im)) {
                        $imdbId = $im[1];
                    }

                    $dist = $cols->length >= 2 ? trim($cols->item(1)->textContent) : '';
                    $scale = $cols->length >= 3 ? trim($cols->item(2)->textContent) : '';

                    $local = null;
                    if ($imdbId) {
                        $local = $this->db->run('SELECT id, title_fa, payload FROM titles WHERE published=1 AND imdb_id=? LIMIT 1', [$imdbId])->fetch();
                    }
                    $lp = $local ? decode($local['payload']) : [];
                    $localPoster = $lp['poster'] ?? ($lp['omdb']['fields']['Poster'] ?? null);

                    $groups[$currentDate][] = [
                        'title' => $title,
                        'title_fa' => $local ? (string)$local['title_fa'] : '',
                        'poster' => $localPoster ?: $poster,
                        'genre' => $genre,
                        'imdb_id' => $imdbId,
                        'distributor' => $dist,
                        'scale' => $scale,
                        'local_id' => $local ? (int)$local['id'] : null
                    ];
                }
            }

            $formattedGroups = [];
            foreach ($groups as $dateLabel => $list) {
                $formattedGroups[] = [
                    'date' => $dateLabel,
                    'count' => count($list),
                    'movies' => $list
                ];
            }

            $result = [
                'ok' => true,
                'source' => 'IMDb & Box Office Mojo Release Calendar',
                'updated_at' => gmdate(DATE_ATOM),
                'groups' => $formattedGroups
            ];

            $this->db->run('DELETE FROM cache WHERE cache_key=?', [$cacheKey]);
            $this->db->run('INSERT INTO cache(cache_key,payload,expires_at) VALUES(?,?,?)', [
                $cacheKey,
                json($result),
                time() + 86400
            ]);

            return $result;
        } catch (\Throwable $e) {
            $cached = $this->db->run('SELECT payload FROM cache WHERE cache_key=?', [$cacheKey])->fetch();
            if ($cached) return decode($cached['payload']);
            return [
                'ok' => false,
                'error' => $e->getMessage(),
                'groups' => []
            ];
        }
    }

    public function news(string $filter = 'all', bool $fresh = false): array {
        $cacheKey = 'cinema:news:v2:' . $filter;
        if (!$fresh) {
            $cached = $this->db->run('SELECT payload, expires_at FROM cache WHERE cache_key=?', [$cacheKey])->fetch();
            if ($cached && (int)$cached['expires_at'] > time()) {
                return decode($cached['payload']);
            }
        }

        $articles = [];

        // 1. Fetch from Persian RSS Feed (Vigiato & Persian entertainment)
        try {
            $xmlStr = $this->curl('https://vigiato.net/feed');
            $xml = @simplexml_load_string($xmlStr);
            if ($xml && isset($xml->channel->item)) {
                $items = iterator_to_array($xml->channel->item, false);
                foreach (array_slice($items, 0, 8) as $item) {
                    if (!secureUrl((string)$item->link)) continue;
                    $desc = (string)$item->description;
                    $img = '';
                    if (preg_match('/<img[^>]+src="([^">]+)"/i', $desc, $im)) {
                        $img = $im[1];
                    }
                    $cleanSummary = trim(strip_tags($desc));
                    $articles[] = [
                        'id' => hash('crc32b', (string)$item->link),
                        'title' => (string)$item->title,
                        'link' => (string)$item->link,
                        'date' => (string)$item->pubDate,
                        'image' => secureUrl($img),
                        'summary' => implode('', array_slice(preg_split('//u', $cleanSummary, -1, PREG_SPLIT_NO_EMPTY) ?: [], 0, 220)),
                        'source' => 'ویجیاتو (سینما و سرگرمی)',
                        'category' => 'world',
                        'category_fa' => 'سینمای جهان و هالیوود'
                    ];
                }
            }
        } catch (\Throwable) {}

        // Only upstream articles are published; no locally invented news or dates.
        $allNews = $articles;

        // Apply filter if specified
        if ($filter !== 'all') {
            $filtered = [];
            foreach ($allNews as $n) {
                if (($n['category'] ?? '') === $filter || ($filter === 'international' && $n['category'] === 'world') || ($filter === 'persian' && $n['category'] === 'iran')) {
                    $filtered[] = $n;
                }
            }
            $allNews = $filtered;
        }

        $result = [
            'ok' => count($articles) > 0,
            'source' => 'فید خبری سینمای ایران و جهان (فارسی)',
            'updated_at' => gmdate(DATE_ATOM),
            'filter' => $filter,
            'items' => array_values($allNews)
        ];

        $this->db->run('DELETE FROM cache WHERE cache_key=?', [$cacheKey]);
        $this->db->run('INSERT INTO cache(cache_key,payload,expires_at) VALUES(?,?,?)', [
            $cacheKey,
            json($result),
            time() + 7200
        ]);

        return $result;
    }
}
