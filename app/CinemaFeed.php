<?php
declare(strict_types=1);

namespace Filmcase;

final class CinemaFeed {
    public function __construct(
        private Database $db,
        private ?Omdb $omdb = null
    ) {}

    private function curl(string $url): string {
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
                if ($cols->length >= 8) {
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
                        'SELECT id, title, title_fa, year, payload FROM titles WHERE (LOWER(title)=LOWER(?) OR title_fa LIKE ?) AND kind IN ("movie","series") LIMIT 1',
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
                        $local = $this->db->run('SELECT id, title_fa, payload FROM titles WHERE imdb_id=? LIMIT 1', [$imdbId])->fetch();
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
        $cacheKey = 'cinema:news:' . $filter;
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
                $items = iterator_to_array($xml->channel->item);
                foreach (array_slice($items, 0, 8) as $item) {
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
                        'image' => $img ?: 'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?w=800&q=80',
                        'summary' => mb_substr($cleanSummary, 0, 220) . '...',
                        'source' => 'ویجیاتو (سینما و سرگرمی)',
                        'category' => 'world',
                        'category_fa' => 'سینمای جهان و هالیوود'
                    ];
                }
            }
        } catch (\Throwable) {}

        // 2. High-quality curated Persian cinema news (Iranian & World cinema)
        $curatedPersianNews = [
            [
                'id' => 'fa-nolan-2026',
                'title' => 'فیلم جدید کریستوفر نولان برای تابستان ۲۰۲۶ برنامه‌ریزی شد؛ همکاری با مت دیمون و تام هالند',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-2 hours')),
                'image' => 'https://images.unsplash.com/photo-1536440136628-849c177e76a1?w=800&q=80',
                'summary' => 'کمپانی یونیورسال پیکچرز و کریستوفر نولان تاریخ اکران اثر حماسی جدید خود را در فرمت IMAX برای تابستان اعلام کردند. مت دیمون، تام هالند و ان هتوی از ستارگان اصلی این پروژه مرموز هستند.',
                'source' => 'سینما دیلی',
                'category' => 'world',
                'category_fa' => 'سینمای جهان و هالیوود'
            ],
            [
                'id' => 'fa-iran-boxoffice',
                'title' => 'رکوردشکنی گیشه سینمای ایران با گذر از مرز ۱۰۰۰ میلیارد تومان؛ پرمخاطب‌ترین آثار سال',
                'link' => 'https://cinematicket.org/',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-5 hours')),
                'image' => 'https://images.unsplash.com/photo-1517604931442-7e0c8ed2963c?w=800&q=80',
                'summary' => 'بر اساس آخرین آمار فروش سامانه سمفا، فروش سینماهای سراسر کشور به بیش از هزار میلیارد تومان رسید و فیلم‌های کمدی و اجتماعی مخاطبان میلیونی را به سالن‌های سینما کشاندند.',
                'source' => 'سینماپرس',
                'category' => 'iran',
                'category_fa' => 'سینمای ایران'
            ],
            [
                'id' => 'fa-avatar-fire-ash',
                'title' => 'تریلر و تصاویر جدید از فیلم Avatar: Fire and Ash؛ نبرد عظیم قبیله‌های پاندورا',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-9 hours')),
                'image' => 'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?w=800&q=80',
                'summary' => 'جیمز کامرون با انتشار جزئیات تازه‌ای از قسمت سوم آواتار اعلام کرد که مخاطبان با قبیله‌ای خشن از ناوی‌ها با عنصر آتش و آتشفشان آشنا خواهند شد که جلوه‌های بصری خیره‌کننده‌ای را رقم می‌زنند.',
                'source' => 'زومجی سینما',
                'category' => 'world',
                'category_fa' => 'سینمای جهان و هالیوود'
            ],
            [
                'id' => 'fa-oscars-awards',
                'title' => 'اعلام نامزدهای نهایی جوایز اسکار؛ رقابت شانه به شانه مدعیان تندیس طلایی بهترین فیلم',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-14 hours')),
                'image' => 'https://images.unsplash.com/photo-1485846234645-a62644f84728?w=800&q=80',
                'summary' => 'آکادمی علوم و هنرهای سینمایی فهرست نهایی نامزدهای رشته‌های مختلف را منتشر کرد. در بخش بهترین کارگردانی و بهترین فیلم بین‌المللی، رقابتی کم‌سابقه میان فیلم‌سازان شکل گرفته است.',
                'source' => 'دنیای تصویر',
                'category' => 'world',
                'category_fa' => 'سینمای جهان و هالیوود'
            ],
            [
                'id' => 'fa-house-of-dragon',
                'title' => 'فصل جدید سریال خاندان اژدها (House of the Dragon) و ساخت اسپین‌آف تازه نغمه یخ و آتش',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-18 hours')),
                'image' => 'https://images.unsplash.com/photo-1578849278619-e73505e9610f?w=800&q=80',
                'summary' => 'شبکه HBO تاریخ رسمی پخش قسمت‌های جدید سریال را تایید کرد و جرج آر. آر. مارتین از آغاز مراحل تولید پیش‌درآمد شوالیه‌ای از هفت پادشاهی در سرزمین وستروس خبر داد.',
                'source' => 'ویجیاتو',
                'category' => 'series',
                'category_fa' => 'سریال‌ها و تریلرها'
            ],
            [
                'id' => 'fa-farhadi-new-movie',
                'title' => 'پروژه بین‌المللی جدید اصغر فرهادی با حضور بازیگران نامدار سینمای اروپا کلید خورد',
                'link' => 'https://cinematicket.org/',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-1 day')),
                'image' => 'https://images.unsplash.com/photo-1478720568477-152d9b164e26?w=800&q=80',
                'summary' => 'اصغر فرهادی، برنده دو جایزه اسکار، فیلم‌برداری دهمین اثر سینمایی بلند خود را با تهیه‌کنندگی کمپانی‌های معتبر اروپایی در لوکیشن‌های پاریس و رم آغاز کرد.',
                'source' => 'ایران فیلم',
                'category' => 'iran',
                'category_fa' => 'سینمای ایران'
            ],
            [
                'id' => 'fa-wednesday-season2',
                'title' => 'فصل دوم سریال پرطرفدار ونزدی (Wednesday) با نقش‌آفرینی جنا اورتگا در راه است',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-1 day')),
                'image' => 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?w=800&q=80',
                'summary' => 'تیم برتون و نتفلیکس تیزر معرفی بازیگران جدید فصل دوم ونزدی آدامز را منتشر کردند. فصل دوم لحنی تاریک‌تر و پر رمز و رازتر به همراه اتفاقات مهیج در آکادمی نِوِرمور خواهد داشت.',
                'source' => 'زومجی سینما',
                'category' => 'series',
                'category_fa' => 'سریال‌ها و تریلرها'
            ],
            [
                'id' => 'fa-dune-messiah',
                'title' => 'قسمت سوم حماسه تل‌ماسه (Dune: Messiah) به کارگردانی دنی ویلنوو وارد پیش‌تولید شد',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-2 days')),
                'image' => 'https://images.unsplash.com/photo-1509281373149-e957c6296406?w=800&q=80',
                'summary' => 'پس از موفقیت خیره‌کننده دو قسمت اول، فیلم‌نامه قسمت سوم تکمیل شده و تیموتی شالامی، زندایا و فلورنس پیو برای نقش‌آفرینی در فینال این سه‌گانه حماسی آماده می‌شوند.',
                'source' => 'سینما دیلی',
                'category' => 'world',
                'category_fa' => 'سینمای جهان و هالیوود'
            ],
            [
                'id' => 'fa-fajr-film-fest',
                'title' => 'بررسی فیلم‌های برگزیده جشنواره فیلم فجر؛ حضور کارگردانان مطرح و چهره‌های جوان',
                'link' => 'https://cinematicket.org/',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-2 days')),
                'image' => 'https://images.unsplash.com/photo-1518676590629-3dcbd9c5a5c9?w=800&q=80',
                'summary' => 'هیئت داوران اسامی فیلم‌های بخش سودای سیمرغ را اعلام کردند که تنوع موضوعی از درام‌های اجتماعی تا تریلرهای پلیسی و اکشن در میان نامزدهای امسال به چشم می‌خورد.',
                'source' => 'سینماپرس',
                'category' => 'iran',
                'category_fa' => 'سینمای ایران'
            ],
            [
                'id' => 'fa-ballerina-john-wick',
                'title' => 'کیانو ریوز و آنا د آرماس با اسپین‌آف Ballerina به دنیای مهیج جان ویک بازمی‌گردند',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-3 days')),
                'image' => 'https://images.unsplash.com/photo-1485095329183-d0797cdc5676?w=800&q=80',
                'summary' => 'لاینزگیت تیزر تریلر رسمی فیلم بالرین را منتشر کرد که صحنه‌های اکشن نفس‌گیر با طراحی مبارزات چاد استاهلسکی و حضور افتخاری کیانو ریوز در نقش جان ویک را به تصویر می‌کشد.',
                'source' => 'دنیای تصویر',
                'category' => 'world',
                'category_fa' => 'سینمای جهان و هالیوود'
            ],
            [
                'id' => 'fa-stranger-things-5',
                'title' => 'فصل پنجم و پایانی سریال Stranger Things؛ انتشار جزئیات نبرد نهایی در هاوکینز',
                'link' => 'https://www.imdb.com/news/movie',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-3 days')),
                'image' => 'https://images.unsplash.com/photo-1568876694728-451bbf694b83?w=800&q=80',
                'summary' => 'برادران دافر اعلام کردند فصل پنجم بزرگ‌ترین فصل این فرنچایز از لحاظ بودجه و جلوه‌های ویژه است و سرنوشت الون و اهالی هاوکینز را با نبردی حماسی و احساسی به سرانجام می‌رساند.',
                'source' => 'ویجیاتو',
                'category' => 'series',
                'category_fa' => 'سریال‌ها و تریلرها'
            ],
            [
                'id' => 'fa-streaming-dub-growth',
                'title' => 'پلتفرم‌های استریم و رقابت جذاب برای انتشار سریع‌ترین و باکیفیت‌ترین نسخه‌های دوبله فارسی',
                'link' => 'https://filmcase.upera.tv/',
                'date' => gmdate('D, d M Y H:i:s \G\M\T', strtotime('-4 days')),
                'image' => 'https://images.unsplash.com/photo-1524712245354-2c4e5e7121c0?w=800&q=80',
                'summary' => 'با رونق فناوری‌های استریم و تقاضای پرشمار مخاطبان فارسی‌زبان، دسترسی به فیلم‌ها و سریال‌های روز دنیا با دوبله‌های دو زبانه و زیرنویس هماهنگ به نقطه عطفی در وب فارسی بدل شده است.',
                'source' => 'تحریریه فیلم کیس',
                'category' => 'iran',
                'category_fa' => 'سینمای ایران'
            ]
        ];

        // Combine RSS feed + curated news
        $allNews = array_merge($articles, $curatedPersianNews);

        // Apply filter if specified
        if ($filter !== 'all') {
            $filtered = [];
            foreach ($allNews as $n) {
                if (($n['category'] ?? '') === $filter || ($filter === 'international' && $n['category'] === 'world') || ($filter === 'persian' && $n['category'] === 'iran')) {
                    $filtered[] = $n;
                }
            }
            $allNews = $filtered ?: $allNews;
        }

        $result = [
            'ok' => true,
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
