<?php
declare(strict_types=1);
ini_set('display_errors','0');
require dirname(__DIR__).'/vendor/autoload.php';
Dotenv\Dotenv::createImmutable(dirname(__DIR__))->safeLoad();
function env(string $name, string $default = ''): string { return (string)($_ENV[$name] ?? (getenv($name) !== false ? getenv($name) : $default)); }
function fail(int $status, string $message): never { http_response_code($status); echo json_encode(['message'=>$message], JSON_UNESCAPED_UNICODE); exit; }
function out(array $data): never { echo json_encode($data, JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES); exit; }
function db(): PDO {
 static $pdo;
 return $pdo ??= new PDO(env('DB_DSN'),env('DB_USER'),env('DB_PASSWORD'),[
  PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION,PDO::ATTR_DEFAULT_FETCH_MODE=>PDO::FETCH_ASSOC,PDO::ATTR_EMULATE_PREPARES=>false]);
}
function query(string $sql, array $args = []): PDOStatement { $q=db()->prepare($sql);$q->execute($args);return $q; }
function randomToken(): string { return bin2hex(random_bytes(32)); }
function digest(string $value): string { return hash_hmac('sha256',$value,env('APP_KEY')); }
function limited(string $key,int $max,int $seconds): void {
 $bucket = digest($key.':'.intdiv(time(),$seconds));
 query('INSERT INTO rate_limits(bucket,hits,expires_at) VALUES(?,1,?) ON DUPLICATE KEY UPDATE hits=hits+1',[$bucket,time()+$seconds]);
 if((int)query('SELECT hits FROM rate_limits WHERE bucket=?',[$bucket])->fetchColumn()>$max) fail(429,'تعداد درخواست زیاد است؛ کمی بعد تلاش کنید.');
}
function ip(): string { return (string)($_SERVER['REMOTE_ADDR'] ?? 'unknown'); }
function identity(string $provider,string $subject,array $profile): array {
 $found=query('SELECT u.* FROM identities i JOIN users u ON u.id=i.user_id WHERE i.provider=? AND i.subject=?',[$provider,$subject])->fetch();
 if($found) return $found;
 $id=bin2hex(random_bytes(16));
 query('INSERT INTO users(id,name,email,phone,created_at) VALUES(?,?,?,?,?)',[$id,$profile['name'] ?? 'کاربر فیلم کیس',$profile['email'] ?? null,$profile['phone'] ?? null,time()]);
 query('INSERT INTO identities(provider,subject,user_id) VALUES(?,?,?)',[$provider,$subject,$id]);
 return query('SELECT * FROM users WHERE id=?',[$id])->fetch();
}
function userView(array $u): array { return ['id'=>$u['id'],'name'=>$u['name'],'phone'=>$u['phone'],'email'=>$u['email'],'is_admin'=>(bool)$u['is_admin']]; }
function sessionFor(array $user): array {
 $token=randomToken();query('INSERT INTO sessions(token_hash,user_id,expires_at) VALUES(?,?,?)',[digest($token),$user['id'],time()+86400*30]);
 return ['token'=>$token,'user'=>userView($user)];
}
function currentUser(bool $admin = false): array {
 $header=$_SERVER['HTTP_AUTHORIZATION'] ?? '';
 if(!preg_match('/^Bearer ([a-f0-9]{64})$/D',$header,$m)) fail(401,'ابتدا وارد حساب شوید.');
 $u=query('SELECT u.* FROM sessions s JOIN users u ON s.user_id=u.id WHERE s.token_hash=? AND s.expires_at>?',[digest($m[1]),time()])->fetch();
 if(!$u) fail(401,'نشست منقضی شده است؛ دوباره وارد شوید.');
 if($admin && !(bool)$u['is_admin']) fail(403,'دسترسی مدیر لازم است.');
 return $u;
}
function sendOtp(string $channel,string $target,string $code): void {
 if($channel==='sms') {
  if(!env('MELIPAYAMAK_USERNAME') || !env('MELIPAYAMAK_PASSWORD') || !env('MELIPAYAMAK_BODY_ID')) fail(503,'سرویس پیامک تنظیم نشده است.');
  $ch=curl_init('https://rest.payamak-panel.com/api/SendSMS/BaseServiceNumber');
  curl_setopt_array($ch,[CURLOPT_POST=>true,CURLOPT_POSTFIELDS=>http_build_query([
   'username'=>env('MELIPAYAMAK_USERNAME'),'password'=>env('MELIPAYAMAK_PASSWORD'),
   'to'=>$target,'text'=>$code,'bodyId'=>env('MELIPAYAMAK_BODY_ID')]),CURLOPT_RETURNTRANSFER=>true,CURLOPT_TIMEOUT=>15,CURLOPT_FOLLOWLOCATION=>false]);
  $body=curl_exec($ch);$http=curl_getinfo($ch,CURLINFO_RESPONSE_CODE);curl_close($ch);
  $result=is_string($body) ? json_decode($body,true) : null;
  if($http!==200 || !is_array($result) || (int)($result['RetStatus'] ?? 0)!==1 || (int)($result['Value'] ?? 0)<=0) throw new RuntimeException('SMS provider failed');
 } else {
  if(!env('SMTP_HOST') || !env('SMTP_FROM')) fail(503,'سرویس ایمیل تنظیم نشده است.');
  $mail=new PHPMailer\PHPMailer\PHPMailer(true);$mail->isSMTP();$mail->Host=env('SMTP_HOST');$mail->Port=(int)env('SMTP_PORT','587');
  $mail->SMTPAuth=true;$mail->Username=env('SMTP_USERNAME');$mail->Password=env('SMTP_PASSWORD');
  $mail->SMTPSecure=$mail->Port===465 ? PHPMailer\PHPMailer\PHPMailer::ENCRYPTION_SMTPS : PHPMailer\PHPMailer\PHPMailer::ENCRYPTION_STARTTLS;
  $mail->CharSet='UTF-8';$mail->setFrom(env('SMTP_FROM'),'فیلم کیس');$mail->addAddress($target);
  $mail->Subject='کد ورود به فیلم کیس';$mail->Body="کد ورود شما: $code\nاعتبار: ۲ دقیقه. این کد را در اختیار دیگران قرار ندهید.";$mail->send();
 }
}
function googleClient(): Google\Client {
 if(!env('GOOGLE_CLIENT_ID') || !env('GOOGLE_CLIENT_SECRET')) fail(503,'ورود با گوگل تنظیم نشده است.');
 $client=new Google\Client();$client->setClientId(env('GOOGLE_CLIENT_ID'));$client->setClientSecret(env('GOOGLE_CLIENT_SECRET'));
 $client->setRedirectUri(env('APP_URL').'?action=google/callback');$client->setScopes(['openid','email','profile']);return $client;
}
function secureUrl(string $url,bool $empty = false): bool { return ($empty && $url==='') || (filter_var($url,FILTER_VALIDATE_URL) && parse_url($url,PHP_URL_SCHEME)==='https' && !parse_url($url,PHP_URL_USER)); }
function validateEditorial(array $d): array {
 $kind=(string)($d['kind'] ?? '');$title=trim((string)($d['title'] ?? ''));$summary=trim((string)($d['summary'] ?? ''));
 $url=trim((string)($d['source_url'] ?? ''));$image=trim((string)($d['image_url'] ?? ''));
 $date=(string)($d['event_date'] ?? '');$status=(string)($d['status'] ?? 'draft');
 if(!in_array($kind,['boxoffice','calendar','news'],true) || $title==='' || strlen($title)>960 || strlen($summary)>20000) fail(422,'نوع محتوا یا عنوان معتبر نیست.');
 if(!secureUrl($url) || strlen($url)>2048 || !secureUrl($image,true) || strlen($image)>2048) fail(422,'آدرس منبع و تصویر باید HTTPS معتبر باشد.');
 if(!in_array($status,['draft','published'],true)) fail(422,'وضعیت محتوا معتبر نیست.');
 if($date!=='' && (!preg_match('/^\d{4}-\d{2}-\d{2}$/D',$date) || !checkdate((int)substr($date,5,2),(int)substr($date,8,2),(int)substr($date,0,4)))) fail(422,'تاریخ باید به شکل میلادی YYYY-MM-DD باشد.');
 $rank=isset($d['rank_no']) ? filter_var($d['rank_no'],FILTER_VALIDATE_INT) : null;
 $gross=isset($d['gross_usd']) ? filter_var($d['gross_usd'],FILTER_VALIDATE_INT) : null;
 $previous=isset($d['previous_rank']) ? filter_var($d['previous_rank'],FILTER_VALIDATE_INT) : null;
 if($kind==='boxoffice' && (!$rank || $rank<1 || $rank>100 || $gross===null || $gross===false || $gross<0 || $date==='')) fail(422,'رتبه، فروش دلاری و تاریخ هفتهٔ گزارش لازم است.');
 if($kind==='calendar' && $date==='') fail(422,'تاریخ انتشار لازم است.');
 if($previous!==null && ($previous===false || $previous<1 || $previous>100)) fail(422,'رتبهٔ قبلی معتبر نیست.');
 $region=trim((string)($d['region'] ?? ''));if(strlen($region)>320) fail(422,'نام منطقه طولانی است.');
 return [$kind,$title,$summary,$url,$image,$date,$region,$rank,$gross,$previous,$status];
}
