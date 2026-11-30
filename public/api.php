<?php
declare(strict_types=1);
use Filmcase\{Database,Http,Catalog,Upera,Omdb,Importer,Browse,Health,CinemaFeed};
use function Filmcase\{config,json,decode};
require __DIR__.'/_bootstrap.php';
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');header('X-Content-Type-Options: nosniff');
ini_set('session.use_strict_mode','1');
session_set_cookie_params(['httponly'=>true,'secure'=>!empty($_SERVER['HTTPS'])&&$_SERVER['HTTPS']!=='off','samesite'=>'Lax','path'=>'/']);
session_start();
$_SESSION['csrf']??=bin2hex(random_bytes(32));
function reply(array $v,int $status=200): never {http_response_code($status);echo json($v);exit;}
function throttle(Database $db,string $bucket,int $limit,int $window): void {
    // Fixed window counter per IP and route. Kept apart from login_attempts so
    // pruning login rows can never reset another route's quota.
    $key=hash('sha256',$bucket.'|'.($_SERVER['REMOTE_ADDR']??''));
    $now=time();
    $row=$db->run('SELECT hits, expires_at FROM rate_limits WHERE bucket_key=?',[$key])->fetch();
    if($row&&(int)$row['expires_at']>$now){
        if((int)$row['hits']>=$limit)reply(['error'=>'تعداد درخواست‌ها زیاد است؛ کمی بعد دوباره امتحان کنید.'],429);
        $db->run('UPDATE rate_limits SET hits=hits+1 WHERE bucket_key=?',[$key]);
        return;
    }
    try{$db->run('INSERT INTO rate_limits(bucket_key,hits,expires_at) VALUES(?,1,?)',[$key,$now+$window]);}
    catch(PDOException){$db->run('UPDATE rate_limits SET hits=hits+1 WHERE bucket_key=?',[$key]);}
}
try {
    $db=new Database();$catalog=new Catalog($db);$http=new Http();$upera=new Upera($db,$http);$omdb=new Omdb($db,$http);$importer=new Importer($catalog,$upera,$omdb);
    $cinemaFeed=new CinemaFeed($db,$omdb);
    $route=(string)($_GET['route']??'catalog');$method=$_SERVER['REQUEST_METHOD'];
    $body=[];
    if($method==='POST'){
        $isUpload = ($route === 'admin/upload');
        $maxLen = $isUpload ? 40 * 1024 * 1024 : 1048576;
        if((int)($_SERVER['CONTENT_LENGTH']??0) > $maxLen)reply(['error'=>'درخواست بیش از حد بزرگ است.'],413);
        if(!hash_equals($_SESSION['csrf'],$_SERVER['HTTP_X_CSRF_TOKEN']??''))reply(['error'=>'نشست معتبر نیست؛ صفحه را دوباره باز کنید.'],403);
        if(!$isUpload){
            $raw=file_get_contents('php://input',false,null,0,1048577);if(strlen($raw)>1048576)reply(['error'=>'درخواست بیش از حد بزرگ است.'],413);
            $body=$raw!==''?decode($raw):[];
        }
    }
    if($route==='session'&&$method==='GET')reply(['csrf'=>$_SESSION['csrf'],'admin'=>!empty($_SESSION['admin']),'name'=>'فیلم کیس']);
    if($route==='login'&&$method==='POST'){
        $ip=hash('sha256',$_SERVER['REMOTE_ADDR']??'');$db->run('DELETE FROM login_attempts WHERE attempted_at<?',[time()-900]);
        if((int)$db->run('SELECT COUNT(*) FROM login_attempts WHERE ip_hash=?',[$ip])->fetchColumn()>=10)reply(['error'=>'تلاش‌های ورود زیاد است؛ ۱۵ دقیقه دیگر امتحان کنید.'],429);
        $db->run('INSERT INTO login_attempts(ip_hash,attempted_at) VALUES(?,?)',[$ip,time()]);
        $admin=$db->run('SELECT * FROM admins WHERE email=?',[strtolower(trim((string)($body['email']??'')))])->fetch();
        if(!$admin||!password_verify((string)($body['password']??''),$admin['password_hash']))reply(['error'=>'اطلاعات ورود درست نیست.'],401);
        session_regenerate_id(true);$_SESSION['admin']=$admin['id'];$_SESSION['csrf']=bin2hex(random_bytes(32));reply(['admin'=>true,'csrf'=>$_SESSION['csrf']]);
    }
    if($route==='logout'&&$method==='POST'){$_SESSION=[];session_regenerate_id(true);reply(['ok'=>true]);}
    if($route==='catalog'&&$method==='GET')reply($catalog->list((string)($_GET['kind']??''),(string)($_GET['q']??''),max(1,min(10000,(int)($_GET['page']??1))),false,$_GET));
    if($route==='facets'&&$method==='GET')reply((new Browse($catalog))->facets());
    if($route==='home'&&$method==='GET')reply(['latest'=>$catalog->list('', '',1,false,['limit'=>12])['items'],'movies'=>$catalog->list('movie','',1,false,['limit'=>12])['items'],'series'=>$catalog->list('series','',1,false,['limit'=>12])['items'],'dubbed'=>$catalog->list('','',1,false,['language'=>'dubbed','sort'=>'updated','limit'=>12])['items'],'episodes'=>$catalog->list('episode','',1,false,['sort'=>'updated','limit'=>12])['items']]);
    if($route==='title'&&$method==='GET')reply($catalog->detail((int)($_GET['id']??0)));
    if($route==='narenj/home'&&$method==='GET'){
        $canonicals=[
            ['id'=>'film-1','title'=>'شب‌های سرد','genre'=>'درام','color'=>'#ff6a00','rating'=>8.4,'synopsis'=>'زنی که پس از ده سال به شهر کودکی‌اش برمی‌گردد و با رازی قدیمی روبه‌رو می‌شود.','continue_progress'=>0.38,'is_series'=>true,'seasons_count'=>2],
            ['id'=>'film-2','title'=>'ردپای آبی','genre'=>'هیجان','color'=>'#1e6bff','rating'=>7.9,'synopsis'=>'تعقیبی نفس‌گیر در بندری که هیچ‌کس در آن اسم واقعی‌اش را نمی‌گوید.','continue_progress'=>0.55,'is_series'=>false],
            ['id'=>'film-3','title'=>'باغ آینه','genre'=>'عاشقانه','color'=>'#e0457b','rating'=>8.1,'synopsis'=>'دو غریبه، یک باغ قدیمی و نامه‌هایی که هرگز ارسال نشدند.','continue_progress'=>0.22,'is_series'=>false],
            ['id'=>'film-4','title'=>'پایتخت ۷','genre'=>'کمدی','color'=>'#ffb703','rating'=>7.6,'synopsis'=>'ماجراهای تازه یک خانواده شلوغ در یک ماه پر از اتفاق.','continue_progress'=>0.80,'is_series'=>true,'seasons_count'=>7],
            ['id'=>'film-5','title'=>'سیاره تنها','genre'=>'علمی‌تخیلی','color'=>'#7c3aed','rating'=>8.7,'synopsis'=>'آخرین ایستگاه فضایی سیگنالی از زمین می‌گیرد؛ سیگنالی که نباید وجود داشته باشد.','continue_progress'=>0.0,'is_series'=>true,'seasons_count'=>2],
            ['id'=>'film-6','title'=>'کوچه رازها','genre'=>'معمایی','color'=>'#10b981','rating'=>8.0,'synopsis'=>'کارآگاهی بازنشسته، یک پرونده بسته‌شده و یک کوچه بن‌بست.','continue_progress'=>0.0,'is_series'=>false],
            ['id'=>'film-7','title'=>'بادبان','genre'=>'ماجرایی','color'=>'#06b6d4','rating'=>7.8,'synopsis'=>'سفری دریایی برای یافتن گنجی که شاید فقط افسانه باشد.','continue_progress'=>0.0,'is_series'=>false],
            ['id'=>'film-8','title'=>'آخرین ایستگاه','genre'=>'درام','color'=>'#ef4444','rating'=>8.2,'synopsis'=>'یک شب، یک قطار و تصمیمی که زندگی چند نفر را عوض می‌کند.','continue_progress'=>0.0,'is_series'=>false],
        ];
        reply([
            'ok'=>true,
            'app'=>'نارنج',
            'hero'=>$canonicals[0],
            'continue_watching'=>array_slice($canonicals,0,4),
            'top_10'=>$canonicals,
            'latest'=>$canonicals,
            'popular'=>array_reverse($canonicals),
            'community'=>[
                ['title'=>'گفتگوی داغ: پایان «شب‌های سرد»','body'=>'۲٬۴۰۰ نظر امروز؛ شما پایان داستان را چطور دیدید؟'],
                ['title'=>'نقد برتر هفته','body'=>'نقد جامع کاربری با سطح طلایی','badge'=>'gold'],
                ['title'=>'بج‌های شما','body'=>'تماشاگر','badges'=>['bronze','silver','gold']]
            ]
        ]);
    }
    if($route==='narenj/catalog'&&$method==='GET'){
        reply(['ok'=>true,'items'=>$catalog->list((string)($_GET['kind']??''),(string)($_GET['q']??''),1,false,['limit'=>24])['items']]);
    }
    if($route==='boxoffice'&&$method==='GET')reply($cinemaFeed->boxOffice(!empty($_GET['refresh'])));
    if($route==='calendar'&&$method==='GET')reply($cinemaFeed->calendar(!empty($_GET['refresh'])));
    if($route==='news'&&$method==='GET')reply($cinemaFeed->news((string)($_GET['filter']??'all'),!empty($_GET['refresh'])));
    if($route==='cron'&&($method==='GET'||$method==='POST')){
        $token=(string)($_GET['token']??$body['token']??'');
        $expected=(string)$db->setting('cron_token',config()['cron_token']??'');
        if($expected===''||!hash_equals($expected,$token))reply(['error'=>'توکن کران جاب معتبر نیست.'],403);
        $work=$importer->work(10);
        $changes=$importer->changes(24,1);
        $nowIso=gmdate(DATE_ATOM);
        $scheduled=$db->run("SELECT id, payload FROM titles WHERE published=0 AND payload LIKE '%publish_at%'")->fetchAll();
        $publishedCount=0;
        foreach($scheduled as $s){
            $p=decode($s['payload']);
            if(!empty($p['publish_at']) && $p['publish_at'] <= $nowIso){
                $db->run('UPDATE titles SET published=1, updated_at=? WHERE id=?', [$nowIso, (int)$s['id']]);
                $publishedCount++;
            }
        }
        $db->run('DELETE FROM login_attempts WHERE attempted_at<?',[time()-86400]);
        $db->run('DELETE FROM rate_limits WHERE expires_at<?',[time()]);
        $db->run('DELETE FROM cache WHERE expires_at<?',[time()]);
        reply(['ok'=>true,'work'=>$work,'changes'=>$changes,'scheduled_published'=>$publishedCount]);
    }
    if($route==='sync-save'&&$method==='POST'){
        throttle($db,'sync-save',10,3600);
        $data=$body['data']??[];
        if(!is_array($data))reply(['error'=>'داده‌ها معتبر نیستند.'],422);
        $payload=json_encode($data, JSON_UNESCAPED_UNICODE|JSON_THROW_ON_ERROR);
        if(strlen($payload)>500000)reply(['error'=>'حجم داده‌ها بیش از حد مجاز است.'],413);
        // The server always issues the code; a client cannot choose or overwrite one.
        $alphabet='ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        do{
            $code='';
            for($i=0;$i<12;$i++)$code.=$alphabet[random_int(0,strlen($alphabet)-1)];
            $taken=$db->run('SELECT 1 FROM cache WHERE cache_key=?',['sync:'.$code])->fetch();
        }while($taken);
        $db->run('INSERT INTO cache(cache_key,payload,expires_at) VALUES(?,?,?)',['sync:'.$code,$payload,time()+(365*86400)]);
        reply(['ok'=>true,'code'=>$code]);
    }
    if($route==='sync-load'&&$method==='GET'){
        throttle($db,'sync-load',20,600);
        $code=strtoupper(trim((string)($_GET['code']??'')));
        if(!preg_match('/^[A-HJ-NP-Z2-9]{12}$/',$code))reply(['error'=>'کد همگام‌سازی نامعتبر است.'],422);
        $row=$db->run('SELECT payload FROM cache WHERE cache_key=? AND expires_at>?',['sync:'.$code,time()])->fetch();
        if(!$row)reply(['error'=>'کد همگام‌سازی پیدا نشد یا منقضی شده است.'],404);
        reply(['ok'=>true,'data'=>decode($row['payload'])]);
    }
    if($route==='report-broken-link'&&$method==='POST'){
        $titleId=(int)($body['title_id']??0);
        if($titleId<=0)reply(['error'=>'شناسه اثر معتبر نیست.'],422);
        $note=mb_substr(trim((string)($body['note']??'گزارش خرابی توسط کاربر')),0,300);
        $mediaId=(int)($body['media_id']??0);
        $db->run('INSERT INTO sync_runs(started_at,operation,status,message) VALUES(?,?,?,?)',[
            gmdate(DATE_ATOM),
            'report_link',
            'reported',
            'گزارش خرابی برای اثر #'.$titleId.($mediaId?' نسخه #'.$mediaId:'').': '.$note
        ]);
        reply(['ok'=>true,'message'=>'گزارش شما ثبت شد و به زودی بررسی خواهد شد.']);
    }
    if($route==='comments'&&$method==='GET'){
        $titleId=(int)($_GET['title_id']??0);
        $row=$db->run('SELECT payload FROM cache WHERE cache_key=?',['comments:'.$titleId])->fetch();
        reply(['comments'=>$row?decode($row['payload']):[]]);
    }
    if($route==='comments'&&$method==='POST'){
        throttle($db,'comment',30,300);
        $titleId=(int)($body['title_id']??0);
        $author=mb_substr(trim((string)($body['author']??'کاربر مهمان')),0,50);
        $text=mb_substr(trim((string)($body['text']??'')),0,1000);
        $rating=max(1,min(10,(int)($body['rating']??10)));
        if($titleId<=0||$text==='')reply(['error'=>'متن دیدگاه نمی‌تواند خالی باشد.'],422);
        $row=$db->run('SELECT payload FROM cache WHERE cache_key=?',['comments:'.$titleId])->fetch();
        $list=$row?decode($row['payload']):[];
        array_unshift($list,[
            'id'=>bin2hex(random_bytes(4)),
            'author'=>$author?:'کاربر مهمان',
            'text'=>$text,
            'rating'=>$rating,
            'at'=>date('Y/m/d H:i')
        ]);
        $list=array_slice($list,0,100);
        $db->run('DELETE FROM cache WHERE cache_key=?',['comments:'.$titleId]);
        $db->run('INSERT INTO cache(cache_key,payload,expires_at) VALUES(?,?,?)',['comments:'.$titleId,json($list),time()+(365*86400*5)]);
        reply(['ok'=>true,'comments'=>$list]);
    }
    if(str_starts_with($route,'admin/')){
        if(empty($_SESSION['admin']))reply(['error'=>'ابتدا وارد پنل شوید.'],401);
        if($route==='admin/catalog'&&$method==='GET')reply($catalog->list((string)($_GET['kind']??''),(string)($_GET['q']??''),max(1,min(10000,(int)($_GET['page']??1))),true,$_GET));
        if($route==='admin/import-plan'&&$method==='GET')reply($importer->importPlan((int)($_GET['id']??0)));
        if($route==='admin/preview'&&$method==='GET')reply($catalog->detail((int)($_GET['id']??0),true));
        if($route==='admin/title'&&$method==='GET')reply($catalog->detail((int)($_GET['id']??0),true));
        if($route==='admin/logs'&&$method==='GET'){
            $status=(string)($_GET['status']??'');if($status!==''&&!in_array($status,['success','error','running'],true))throw new InvalidArgumentException('وضعیت گزارش معتبر نیست.');
            $params=$status!==''?[$status]:[];$where=$status!==''?' WHERE status=?':'';$page=max(1,min(10000,(int)($_GET['page']??1)));
            $total=(int)$db->run('SELECT COUNT(*) FROM sync_runs'.$where,$params)->fetchColumn();
            reply(['items'=>$db->run('SELECT * FROM sync_runs'.$where.' ORDER BY id DESC LIMIT 20 OFFSET '.(($page-1)*20),$params)->fetchAll(),'total'=>$total,'page'=>$page,'last_page'=>max(1,(int)ceil($total/20))]);
        }
        if($route==='admin/health'&&$method==='GET')reply(Health::inspect($db));
        if($route==='admin/backup'&&$method==='GET'){
            $driver=$db->pdo->getAttribute(PDO::ATTR_DRIVER_NAME);
            $filename='filmcase-backup-'.gmdate('Y-m-d-His');
            if($driver==='sqlite'){
                $path=dirname(__DIR__).'/storage/filmcase.sqlite';
                if(!is_file($path))reply(['error'=>'فایل دیتابیس یافت نشد.'],404);
                header('Content-Type: application/x-sqlite3');
                header('Content-Disposition: attachment; filename="'.$filename.'.sqlite"');
                header('Content-Length: '.filesize($path));
                readfile($path);
                exit;
            }
            header('Content-Type: text/plain; charset=utf-8');
            header('Content-Disposition: attachment; filename="'.$filename.'.sql"');
            echo "-- Filmcase Database Export\n-- Date: ".gmdate(DATE_ATOM)."\n\n";
            foreach(['settings','admins','titles','title_aliases','sources','media','cache','sync_runs'] as $tbl){
                $rows=$db->run('SELECT * FROM '.$tbl)->fetchAll();
                if(!$rows)continue;
                echo "-- Table: $tbl\n";
                foreach($rows as $r){
                    $keys=array_keys($r);
                    $vals=array_map(fn($v)=>$v===null?'NULL':$db->pdo->quote((string)$v), array_values($r));
                    echo "INSERT INTO $tbl (".implode(',',$keys).") VALUES (".implode(',',$vals).");\n";
                }
                echo "\n";
            }
            exit;
        }
        if($route==='admin/check-links'&&$method==='POST'){
            $mediaRows=$db->run('SELECT id, stream_url, download_url FROM media WHERE stream_url IS NOT NULL OR download_url IS NOT NULL ORDER BY id DESC LIMIT 50')->fetchAll();
            $results=['total'=>count($mediaRows),'ok'=>0,'failed'=>0,'items'=>[]];
            foreach($mediaRows as $m){
                $url=$m['stream_url']?:$m['download_url'];
                $ch=curl_init($url);
                curl_setopt_array($ch, [
                    CURLOPT_NOBODY=>true,
                    CURLOPT_TIMEOUT=>4,
                    CURLOPT_CONNECTTIMEOUT=>3,
                    CURLOPT_FOLLOWLOCATION=>true,
                    CURLOPT_MAXREDIRS=>3,
                    CURLOPT_SSL_VERIFYPEER=>false
                ]);
                curl_exec($ch);
                $code=(int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
                curl_close($ch);
                $ok=($code>=200 && $code<400);
                if($ok)$results['ok']++;else $results['failed']++;
                $results['items'][]=['id'=>(int)$m['id'],'url'=>$url,'status_code'=>$code,'ok'=>$ok];
            }
            reply($results);
        }
        if($route==='admin/status'&&$method==='GET')reply(['titles'=>(int)$db->run('SELECT COUNT(*) FROM titles')->fetchColumn(),'media'=>(int)$db->run('SELECT COUNT(*) FROM media')->fetchColumn(),'metrics'=>(new Browse($catalog))->dashboard(),'runs'=>$db->run('SELECT * FROM sync_runs ORDER BY id DESC LIMIT 20')->fetchAll(),'configured'=>['omdb'=>!!$db->setting('omdb_key',config()['omdb_key']),'upera_ref'=>!!$db->setting('upera_ref',config()['upera_ref']),'upera_token'=>!!$db->setting('upera_token',config()['upera_token'])],'blocked_owners'=>$db->setting('blocked_owners',config()['blocked_owners'])]);
        if($method!=='POST')reply(['error'=>'مسیر پیدا نشد.'],404);
        switch($route){
            case 'admin/manual-episode':
                $row=[];foreach(Filmcase\SeriesSheet::HEADERS as $key)$row[$key]=trim((string)($body[$key]??''));
                $row['_row']=2;
                $errors=Filmcase\SeriesSheet::validate([$row]);
                if($errors)throw new InvalidArgumentException($errors[0]['error']);
                reply(['saved'=>Filmcase\SeriesSheet::save($catalog,(int)($body['series_id']??0),[$row],!empty($body['published']))]);
            case 'admin/bulk-publish':
                $ids=$body['ids']??[];if(!is_array($ids)||!$ids||count($ids)>48)throw new InvalidArgumentException('یک تا ۴۸ عنوان انتخاب کنید.');
                $ids=array_values(array_unique(array_map('intval',$ids)));foreach($ids as$id)$catalog->getRow($id);
                $db->run('UPDATE titles SET published=? WHERE id IN ('.implode(',',array_fill(0,count($ids),'?')).')',[!empty($body['published'])?1:0,...$ids]);reply(['updated'=>count($ids)]);
            case 'admin/delete-title':
                $id = (int)($body['id'] ?? 0);
                if ($id <= 0) throw new InvalidArgumentException('شناسه اثر معتبر نیست.');
                reply(['ok' => $catalog->delete($id), 'deleted' => $id]);
            case 'admin/import-upera':
                $uperaId = (string)($body['upera_id'] ?? $body['id'] ?? '');
                $kind = !empty($body['kind']) ? (string)$body['kind'] : null;
                $publish = !array_key_exists('publish', $body) || !empty($body['publish']);
                $titleId = !empty($body['title_id']) ? (int)$body['title_id'] : null;
                reply($importer->importFromUpera($uperaId, $kind, $publish, $titleId));
            case 'admin/auto-import':
                $input=(string)($body['imdb_id']??$body['query']??'');
                $publish=!array_key_exists('publish',$body)||!empty($body['publish']);
                reply($importer->autoImport($input,$publish));
            case 'admin/resolve-imdb':reply($importer->resolveImdb((string)($body['imdb_id']??'')));
            case 'admin/discover-imdb':reply($importer->discoverImdb((int)($body['id']??0),(int)($body['traffic']??1)));
            case 'admin/settings':
                foreach(['omdb_key','upera_ref','upera_token']as$key){if(isset($body[$key])&&$body[$key]!==''){$value=trim((string)$body[$key]);if(strlen($value)>2000)throw new InvalidArgumentException('مقدار تنظیمات طولانی است.');$db->set($key,$value);}}
                if(isset($body['blocked_owners'])){
                    $owners=$body['blocked_owners'];if(!is_array($owners)||count($owners)>1000)throw new InvalidArgumentException('فهرست صاحب محتوا معتبر نیست.');
                    foreach($owners as$o)if(!preg_match('/^\d+$/',(string)$o))throw new InvalidArgumentException('شناسه صاحب محتوا عددی است.');
                    $db->set('blocked_owners',array_map('strval',$owners));
                }reply(['saved'=>true]);
            case 'admin/import-page':reply($importer->page((string)($body['kind']??'movie'),max(1,(int)($body['page']??1)),(int)($body['traffic']??1)));
            case 'admin/import-detail':reply($importer->details((string)($body['kind']??'movie'),(string)($body['provider_id']??'')));
            case 'admin/enrich':reply($importer->enrich((int)($body['id']??0)));
            case 'admin/links':reply($importer->links((string)($body['kind']??'movie'),(string)($body['provider_id']??'')));
            case 'admin/upload':
                $file = $_FILES['file'] ?? [];
                if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
                    reply(['error' => 'فایلی انتخاب نشده یا بارگذاری ناموفق بود.'], 400);
                }
                $origName = basename((string)($file['name'] ?? 'upload'));
                $ext = strtolower(pathinfo($origName, PATHINFO_EXTENSION));
                $allowedImages = ['jpg', 'jpeg', 'png', 'webp', 'avif', 'gif'];
                $allowedVideos = ['mp4', 'webm', 'mkv', 'mov'];
                $isImg = in_array($ext, $allowedImages, true);
                $isVid = in_array($ext, $allowedVideos, true);
                if (!$isImg && !$isVid) {
                    reply(['error' => 'فرمت فایل مجاز نیست. لطفاً تصویر (JPG, PNG, WebP) یا ویدیو (MP4, WebM) انتخاب کنید.'], 400);
                }
                $subDir = $isImg ? 'covers' : 'trailers';
                $targetDir = dirname(__DIR__) . '/public/uploads/' . $subDir;
                if (!is_dir($targetDir)) {
                    mkdir($targetDir, 0755, true);
                }
                $newFileName = ($isImg ? 'cover_' : 'trailer_') . bin2hex(random_bytes(8)) . '.' . $ext;
                $dest = $targetDir . '/' . $newFileName;
                if (!move_uploaded_file($file['tmp_name'], $dest)) {
                    reply(['error' => 'خطا در ذخیره‌سازی فایل روی سرور.'], 500);
                }
                $publicUrl = 'uploads/' . $subDir . '/' . $newFileName;
                reply(['ok' => true, 'url' => $publicUrl, 'type' => $isImg ? 'image' : 'video', 'name' => $origName]);
            case 'admin/changes':reply($importer->changes((int)($body['hours']??24),(int)($body['traffic']??1)));
            case 'admin/update-title':reply(['id'=>$catalog->edit((int)($body['id']??0),$body)]);
            case 'admin/media':
                if(($body['source_id']??'manual')==='manual')$body=Filmcase\MediaParser::filmcaseInput($body);
                reply(['id'=>$catalog->media((int)($body['title_id']??0),$body)]);
            case 'admin/delete-media':$db->run('DELETE FROM media WHERE id=?',[(int)($body['id']??0)]);reply(['deleted'=>true]);
            case 'admin/publish':$catalog->getRow((int)$body['id']);$db->run('UPDATE titles SET published=? WHERE id=?',[!empty($body['published'])?1:0,(int)$body['id']]);reply(['saved'=>true]);
            case 'admin/imdb':
                $id=(int)($body['id']??0);$catalog->getRow($id);$imdb=(string)($body['imdb_id']??'');if(!preg_match('/^tt\d{7,10}$/',$imdb))throw new InvalidArgumentException('شناسه IMDb معتبر نیست.');
                $row=$catalog->getRow($id);$payload=decode($row['payload']);unset($payload['omdb']);
                $db->run('UPDATE titles SET imdb_id=?,payload=? WHERE id=?',[$imdb,json($payload),$id]);reply(['saved'=>true]);
        }
    }
    reply(['error'=>'مسیر پیدا نشد.'],404);
}catch(OutOfBoundsException $e){reply(['error'=>$e->getMessage()],404);}
catch(InvalidArgumentException|JsonException $e){reply(['error'=>$e->getMessage()],422);}
catch(PDOException $e){error_log('Filmcase database error: '.$e->getCode());reply(['error'=>'دیتابیس آماده نیست یا عملیات ذخیره انجام نشد. راهنمای نصب را بررسی کنید.'],503);}
catch(Throwable $e){error_log('Filmcase request failed: '.get_class($e));reply(['error'=>$e->getMessage()],502);}

