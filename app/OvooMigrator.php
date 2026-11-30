<?php
declare(strict_types=1);
namespace Filmcase;

final class OvooMigrator {
    public function __construct(private Database $db) {}

    public function migrate(string $sqlPath): array {
        if (!is_file($sqlPath)) {
            throw new \InvalidArgumentException('فایل SQL پیدا نشد: ' . $sqlPath);
        }

        $genres = [];
        $countries = [];
        $stars = [];
        $seasons = [];
        $videoMap = []; // legacy videos_id => ['id' => int, 'kind' => string, 'published' => int]

        $stats = [
            'videos_processed' => 0,
            'videos_created' => 0,
            'videos_updated' => 0,
            'episodes_created' => 0,
            'media_saved' => 0,
            'media_skipped' => 0,
        ];

        // Pass 1: Lookup tables (genre, country, star, seasons) and root titles (videos)
        $this->db->pdo->beginTransaction();
        try {
            $this->streamTables($sqlPath, ['genre', 'country', 'star', 'seasons', 'videos'], function (string $table, array $row) use (&$genres, &$countries, &$stars, &$seasons, &$videoMap, &$stats): void {
                if ($table === 'genre') {
                    $genres[(int)$row['genre_id']] = trim((string)($row['name'] ?? ''));
                } elseif ($table === 'country') {
                    $countries[(int)$row['country_id']] = trim((string)($row['description'] ?: $row['name'] ?? ''));
                } elseif ($table === 'star') {
                    $stars[(int)$row['star_id']] = trim((string)($row['star_name'] ?? ''));
                } elseif ($table === 'seasons') {
                    $seasons[(int)$row['seasons_id']] = [
                        'videos_id' => (int)$row['videos_id'],
                        'season_no' => $this->parseSeasonNumber((string)($row['seasons_name'] ?? ''), (int)($row['order'] ?? 0), (int)($row['seasons_num'] ?? 0)),
                        'dubbed' => (int)($row['dubbed'] ?? 0),
                        'quality' => (string)($row['quality'] ?? ''),
                    ];
                } elseif ($table === 'videos') {
                    $this->importVideo($row, $genres, $countries, $stars, $videoMap, $stats);
                }
            });
            $this->db->pdo->commit();
        } catch (\Throwable $e) {
            $this->db->pdo->rollBack();
            throw $e;
        }

        // Pass 2: Episodes and Media links (video_file, episodes)
        $episodeMap = []; // "parentId:seasonNo:episodeNo" => episodeTitleId
        $this->db->pdo->beginTransaction();
        try {
            $this->streamTables($sqlPath, ['video_file', 'episodes'], function (string $table, array $row) use (&$seasons, &$videoMap, &$episodeMap, &$stats): void {
                if ($table === 'video_file') {
                    $vid = (int)($row['videos_id'] ?? 0);
                    if (!isset($videoMap[$vid])) { $stats['media_skipped']++; return; }
                    $this->importMediaRow($videoMap[$vid]['id'], $row, 'ovoo:vf:' . ($row['video_file_id'] ?? ''), $stats);
                } elseif ($table === 'episodes') {
                    $vid = (int)($row['videos_id'] ?? 0);
                    if (!isset($videoMap[$vid])) { $stats['media_skipped']++; return; }
                    $parent = $videoMap[$vid];
                    $sid = (int)($row['seasons_id'] ?? 0);
                    $seasonNo = $seasons[$sid]['season_no'] ?? 1;
                    $epNo = $this->parseEpisodeNumber((string)($row['episodes_name'] ?? ''), (int)($row['order'] ?? 0));
                    $epKey = $parent['id'] . ':' . $seasonNo . ':' . $epNo;

                    if (!isset($episodeMap[$epKey])) {
                        $episodeMap[$epKey] = $this->upsertEpisode($parent['id'], $seasonNo, $epNo, (string)($row['episodes_name'] ?? ''), $parent['published'], $stats);
                    }
                    $epId = $episodeMap[$epKey];
                    if (isset($seasons[$sid]) && !isset($row['dubbed'])) {
                        $row['dubbed'] = $seasons[$sid]['dubbed'];
                    }
                    if (isset($seasons[$sid]) && empty($row['quality'])) {
                        $row['quality'] = $seasons[$sid]['quality'];
                    }
                    $this->importMediaRow($epId, $row, 'ovoo:ep:' . ($row['episodes_id'] ?? ''), $stats);
                }
            });
            $this->db->pdo->commit();
        } catch (\Throwable $e) {
            $this->db->pdo->rollBack();
            throw $e;
        }

        return ['ok' => true] + $stats;
    }

    private function importVideo(array $row, array $genres, array $countries, array $stars, array &$videoMap, array &$stats): void {
        $stats['videos_processed']++;
        $vid = (int)$row['videos_id'];
        $kind = ((int)($row['is_tvseries'] ?? 0)) === 1 ? 'series' : 'movie';
        $rawImdb = trim((string)($row['imdbid'] ?? ''));
        $imdb = preg_match('/^tt\d{7,10}$/i', $rawImdb) ? strtolower($rawImdb) : null;
        $published = ((int)($row['publication'] ?? 0)) === 1 ? 1 : 0;

        $titleFa = trim((string)($row['title'] ?? ''));
        $enTitle = $this->guessEnglishTitle($row) ?: $titleFa;
        if ($enTitle === '') return;

        $year = '';
        if (preg_match('/(\d{4})/', (string)($row['release'] ?? ''), $ym)) {
            $year = $ym[1];
        }

        $resolveList = static function (?string $csv, array $map): string {
            if (!$csv) return '';
            $out = [];
            foreach (explode(',', $csv) as $id) {
                $id = (int)trim($id);
                if ($id > 0 && isset($map[$id]) && $map[$id] !== '') {
                    $out[] = $map[$id];
                }
            }
            return implode(', ', array_unique($out));
        };

        $genreStr = $resolveList($row['genre'] ?? '', $genres);
        $countryStr = $resolveList($row['country'] ?? '', $countries);
        $directorStr = $resolveList($row['director'] ?? '', $stars);
        $writerStr = $resolveList($row['writer'] ?? '', $stars);
        $actorsStr = implode(', ', array_slice(array_filter(explode(', ', $resolveList($row['stars'] ?? '', $stars))), 0, 12));
        $rating = is_numeric($row['imdb_rating'] ?? null) ? (string)round((float)$row['imdb_rating'], 1) : null;
        $runtime = trim((string)($row['runtime'] ?? ''));
        $desc = trim((string)($row['description'] ?? ''));

        $identity = $imdb ? ($kind . ':' . $imdb) : ('ovoo:' . $kind . ':' . $vid);
        $existing = null;
        if ($imdb) {
            $existing = $this->db->run('SELECT * FROM titles WHERE imdb_id=? AND kind=? AND parent_id IS NULL ORDER BY id LIMIT 1', [$imdb, $kind])->fetch();
        }
        if (!$existing) {
            $existing = $this->db->run('SELECT * FROM titles WHERE identity_key=?', [$identity])->fetch();
        }

        $payload = $existing ? decode($existing['payload']) : [];
        $payload['upera'] = array_replace([
            'name' => $enTitle,
            'name_fa' => $titleFa,
            'overview_fa' => $desc,
            'genre' => $genreStr,
            'rate' => $rating,
            'runtime' => $runtime,
            'year' => $year,
        ], $payload['upera'] ?? []);

        if (empty($payload['omdb']['fields'])) {
            $payload['omdb'] = [
                'fields' => [
                    'Title' => $enTitle,
                    'Year' => $year,
                    'Genre' => $genreStr ?: null,
                    'Country' => $countryStr ?: null,
                    'Director' => $directorStr ?: null,
                    'Writer' => $writerStr ?: null,
                    'Actors' => $actorsStr ?: null,
                    'Runtime' => $runtime ?: null,
                    'imdbRating' => $rating,
                    'imdbID' => $imdb,
                    'Type' => $kind,
                ],
                'fetched_at' => gmdate(DATE_ATOM),
            ];
        }

        $payload['ovoo'] = [
            'videos_id' => $vid,
            'tmdb_or_raw_imdb' => $rawImdb,
            'slug' => $row['slug'] ?? '',
            'trailer' => $row['trailler_youtube_source'] ?? '',
            'is_paid' => (int)($row['is_paid'] ?? 0),
        ];

        $now = gmdate(DATE_ATOM);
        if ($existing) {
            $id = (int)$existing['id'];
            $this->db->run(
                'UPDATE titles SET imdb_id=COALESCE(imdb_id,?), title=CASE WHEN title="" THEN ? ELSE title END, title_fa=CASE WHEN title_fa="" THEN ? ELSE title_fa END, year=CASE WHEN year="" THEN ? ELSE year END, published=CASE WHEN published=0 THEN ? ELSE published END, payload=?, updated_at=? WHERE id=?',
                [$imdb, $enTitle, $titleFa, $year, $published, json($payload), $now, $id]
            );
            $stats['videos_updated']++;
        } else {
            $this->db->run(
                'INSERT INTO titles(identity_key,kind,imdb_id,title,title_fa,year,published,payload,updated_at) VALUES(?,?,?,?,?,?,?,?,?)',
                [$identity, $kind, $imdb, $enTitle, $titleFa, $year, $published, json($payload), $now]
            );
            $id = (int)$this->db->pdo->lastInsertId();
            $stats['videos_created']++;
        }

        $videoMap[$vid] = ['id' => $id, 'kind' => $kind, 'published' => $published];
    }

    private function upsertEpisode(int $parentId, int $seasonNo, int $epNo, string $epName, int $published, array &$stats): int {
        $identity = 'episode:' . $parentId . ':' . $seasonNo . ':' . $epNo;
        $existing = $this->db->run('SELECT id FROM titles WHERE identity_key=?', [$identity])->fetch();
        if ($existing) return (int)$existing['id'];

        $title = $epName !== '' ? $epName : ('قسمت ' . $epNo);
        $this->db->run(
            'INSERT INTO titles(identity_key,kind,imdb_id,parent_id,season_no,episode_no,title,title_fa,year,published,payload,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)',
            [$identity, 'episode', null, $parentId, $seasonNo, $epNo, $title, $title, '', $published, json(['ovoo' => ['migrated' => true]]), gmdate(DATE_ATOM)]
        );
        $stats['episodes_created']++;
        return (int)$this->db->pdo->lastInsertId();
    }

    private function importMediaRow(int $titleId, array $row, string $sourceId, array &$stats): void {
        $fileUrl = trim((string)($row['file_url'] ?? ''));
        $dlUrl = trim((string)($row['download_url'] ?? ''));
        $url = $fileUrl !== '' ? $fileUrl : $dlUrl;
        if ($url === '' || !secureUrl($url)) { $stats['media_skipped']++; return; }

        $host = strtolower((string)parse_url($url, PHP_URL_HOST));
        $isPaid = str_contains($host, 'upera.shop') || str_contains($host, 'plus.upera.tv');
        if ($isPaid) {
            $fp = hash('sha256', $sourceId . '|paid|' . $url);
            $this->saveMedia($titleId, $sourceId, $fp, 'dubbed', '720', null, null, $url, 'paid', '', $stats);
            return;
        }

        // Skip raw HLS playlist entries that don't carry a standard quality code
        if (str_contains(strtolower($url), '-hls.m3u8')) { $stats['media_skipped']++; return; }

        $language = null;
        $quality = null;
        $fileId = null;

        try {
            $parsed = MediaParser::parse($url);
            $language = $parsed['language'];
            $quality = $parsed['quality'];
            $fileId = $parsed['upera_file_id'];
        } catch (\InvalidArgumentException) {
            $label = strtolower((string)($row['label'] ?? $row['quality_text'] ?? $row['episodes_name'] ?? ''));
            $isDubbed = ((int)($row['dubbed'] ?? 0)) === 1 || str_contains($label, 'دوبله') || str_contains($label, 'dub');
            $language = $isDubbed ? 'dubbed' : 'subtitled';

            $haystack = strtoupper((string)($row['quality'] ?? '') . ' ' . $label . ' ' . $url);
            if (str_contains($haystack, 'BLURAY')) $quality = 'BLURAY';
            elseif (str_contains($haystack, 'HQ_1080') || str_contains($haystack, 'HQ1080')) $quality = 'HQ_1080';
            elseif (str_contains($haystack, '1080')) $quality = '1080';
            elseif (str_contains($haystack, '480')) $quality = '480';
            else $quality = '720';
            $fileId = md5($url);
        }

        $stream = ($fileUrl !== '' && secureUrl($fileUrl)) ? $fileUrl : null;
        $download = ($dlUrl !== '' && secureUrl($dlUrl)) ? $dlUrl : $stream;
        $sizeLabel = trim((string)($row['size_text'] ?? ''));
        $fp = hash('sha256', $titleId . '|' . $fileId . '|' . $language . '|' . $quality);

        $this->saveMedia($titleId, $sourceId, $fp, $language, $quality, $stream, $download, null, 'free', $sizeLabel, $stats);
    }

    private function saveMedia(int $titleId, string $sourceId, string $fp, string $lang, string $quality, ?string $stream, ?string $download, ?string $purchase, string $access, string $size, array &$stats): void {
        $old = $this->db->run('SELECT id FROM media WHERE fingerprint=?', [$fp])->fetch();
        $v = [$titleId, $sourceId, $fp, $lang, $quality, $stream, $download, $purchase, $access, substr($size, 0, 64), gmdate(DATE_ATOM)];
        if ($old) {
            $this->db->run('UPDATE media SET title_id=?,source_id=?,fingerprint=?,language=?,quality=?,stream_url=?,download_url=?,purchase_url=?,access_mode=?,size_label=?,updated_at=? WHERE id=?', [...$v, $old['id']]);
        } else {
            $this->db->run('INSERT INTO media(title_id,source_id,fingerprint,language,quality,stream_url,download_url,purchase_url,access_mode,size_label,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)', $v);
        }
        $stats['media_saved']++;
    }

    private function guessEnglishTitle(array $row): string {
        foreach (['focus_keyword', 'tags', 'seo_title'] as $k) {
            $val = trim((string)($row[$k] ?? ''));
            if ($val === '') continue;
            foreach (explode(',', $val) as $part) {
                $part = trim($part);
                if ($part !== '' && preg_match('/^[A-Za-z0-9\s:\-\'\.\!\?&,]+$/', $part)) {
                    return $part;
                }
            }
        }
        $slug = trim((string)($row['slug'] ?? ''));
        if ($slug !== '' && preg_match('/^[a-z0-9\-]+$/i', $slug)) {
            return ucwords(str_replace('-', ' ', $slug));
        }
        return '';
    }

    private function parseSeasonNumber(string $name, int $order, int $num): int {
        if ($num > 0) return $num;
        $name = $this->faToEnDigits($name);
        if (preg_match('/(\d+)/', $name, $m)) return (int)$m[1];
        $ordinals = ['اول' => 1, 'دوم' => 2, 'سوم' => 3, 'چهارم' => 4, 'پنجم' => 5, 'ششم' => 6, 'هفتم' => 7, 'هشتم' => 8, 'نهم' => 9, 'دهم' => 10];
        foreach ($ordinals as $word => $n) {
            if (str_contains($name, $word)) return $n;
        }
        return max(1, $order);
    }

    private function parseEpisodeNumber(string $name, int $order): int {
        $name = $this->faToEnDigits($name);
        if (preg_match('/(\d+)/', $name, $m)) return (int)$m[1];
        return max(1, $order);
    }

    private function faToEnDigits(string $s): string {
        return strtr($s, ['۰'=>'0','۱'=>'1','۲'=>'2','۳'=>'3','۴'=>'4','۵'=>'5','۶'=>'6','۷'=>'7','۸'=>'8','۹'=>'9','٠'=>'0','١'=>'1','٢'=>'2','٣'=>'3','٤'=>'4','٥'=>'5','٦'=>'6','٧'=>'7','٨'=>'8','٩'=>'9']);
    }

    private function streamTables(string $path, array $targets, callable $onRow): void {
        $fh = fopen($path, 'rb');
        if (!$fh) throw new \RuntimeException('خطا در باز کردن فایل SQL.');
        $currentTable = null;
        $columns = [];
        $buffer = '';

        while (($line = fgets($fh)) !== false) {
            if ($currentTable === null) {
                if (preg_match('/^INSERT INTO `([^`]+)`\s*\(([^)]+)\)\s*VALUES\s*(.*)$/s', $line, $m)) {
                    $tbl = $m[1];
                    if (in_array($tbl, $targets, true)) {
                        $currentTable = $tbl;
                        $columns = array_map(static fn($c) => trim($c, " `\t\r\n"), explode(',', $m[2]));
                        $buffer = trim($m[3]);
                        if ($buffer !== '' && str_ends_with($buffer, ';')) {
                            $this->parseAndEmit($currentTable, $columns, substr($buffer, 0, -1), $onRow);
                            $currentTable = null;
                            $buffer = '';
                        }
                    }
                }
                continue;
            }

            $buffer .= $line;
            $trimmed = rtrim($buffer);
            if (str_ends_with($trimmed, ';')) {
                $this->parseAndEmit($currentTable, $columns, substr($trimmed, 0, -1), $onRow);
                $currentTable = null;
                $buffer = '';
            }
        }
        fclose($fh);
    }

    private function parseAndEmit(string $table, array $columns, string $valuesSql, callable $onRow): void {
        $len = strlen($valuesSql);
        $i = 0;
        while ($i < $len) {
            while ($i < $len && $valuesSql[$i] !== '(') $i++;
            if ($i >= $len) break;
            $i++; // skip '('
            $row = [];
            $colIdx = 0;
            while ($i < $len) {
                while ($i < $len && ($valuesSql[$i] === ' ' || $valuesSql[$i] === "\t" || $valuesSql[$i] === "\r" || $valuesSql[$i] === "\n")) $i++;
                if ($i >= $len) break;
                if ($valuesSql[$i] === ')') { $i++; break; }

                $val = null;
                if ($valuesSql[$i] === '\'') {
                    $i++;
                    $str = '';
                    while ($i < $len) {
                        $ch = $valuesSql[$i];
                        if ($ch === '\\' && $i + 1 < $len) {
                            $next = $valuesSql[$i + 1];
                            $str .= match ($next) {
                                'n' => "\n", 'r' => "\r", 't' => "\t", '0' => "\0",
                                default => $next,
                            };
                            $i += 2;
                            continue;
                        }
                        if ($ch === '\'') {
                            if ($i + 1 < $len && $valuesSql[$i + 1] === '\'') {
                                $str .= '\'';
                                $i += 2;
                                continue;
                            }
                            $i++;
                            break;
                        }
                        $str .= $ch;
                        $i++;
                    }
                    $val = $str;
                } elseif ($valuesSql[$i] === 'b' && $i + 1 < $len && $valuesSql[$i + 1] === '\'') {
                    $i += 2;
                    $end = strpos($valuesSql, '\'', $i);
                    $val = $end !== false ? substr($valuesSql, $i, $end - $i) : '0';
                    $i = $end !== false ? $end + 1 : $len;
                } else {
                    $start = $i;
                    while ($i < $len && $valuesSql[$i] !== ',' && $valuesSql[$i] !== ')') $i++;
                    $raw = trim(substr($valuesSql, $start, $i - $start));
                    $val = strcasecmp($raw, 'NULL') === 0 ? null : $raw;
                }

                if (isset($columns[$colIdx])) {
                    $row[$columns[$colIdx]] = $val;
                }
                $colIdx++;

                while ($i < $len && ($valuesSql[$i] === ' ' || $valuesSql[$i] === "\t" || $valuesSql[$i] === "\r" || $valuesSql[$i] === "\n")) $i++;
                if ($i < $len && $valuesSql[$i] === ',') { $i++; continue; }
                if ($i < $len && $valuesSql[$i] === ')') { $i++; break; }
            }
            if ($row) $onRow($table, $row);
        }
    }
}
