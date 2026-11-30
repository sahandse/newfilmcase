<?php
declare(strict_types=1);
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');header('Referrer-Policy: no-referrer');header('X-Content-Type-Options: nosniff');
require dirname(__DIR__).'/src/bootstrap.php';
$origin=$_SERVER['HTTP_ORIGIN'] ?? '';
$allowed=array_filter(array_map('trim',explode(',',env('ALLOWED_ORIGINS'))));
if($origin!=='') {
 if(!in_array($origin,$allowed,true)) fail(403,'مبدأ درخواست مجاز نیست.');
 header('Access-Control-Allow-Origin: '.$origin);header('Vary: Origin');
 header('Access-Control-Allow-Headers: Content-Type, Authorization');header('Access-Control-Allow-Methods: POST, OPTIONS');
}
if($_SERVER['REQUEST_METHOD']==='OPTIONS') { http_response_code(204);exit; }
if(strlen(env('APP_KEY'))<64 || !secureUrl(env('APP_URL')) || !secureUrl(env('WEB_URL'))) fail(503,'تنظیمات سرویس کامل نیست.');
$action=(string)($_GET['action'] ?? '');
if($_SERVER['REQUEST_METHOD']!=='POST' && !in_array($action,['google/start','google/callback'],true)) fail(405,'روش درخواست مجاز نیست.');
if((int)($_SERVER['CONTENT_LENGTH'] ?? 0)>32768) fail(413,'حجم درخواست زیاد است.');
$raw=file_get_contents('php://input',false,null,0,32769);
if(strlen($raw)>32768) fail(413,'حجم درخواست زیاد است.');
$d=json_decode($raw,true) ?? [];if(!is_array($d)) fail(400,'درخواست معتبر نیست.');
try {
 if($action==='otp/request') {
  $channel=(string)($d['channel'] ?? '');$target=trim((string)($d['target'] ?? ''));
  if($channel==='email') $target=strtolower($target);
  if(!in_array($channel,['sms','email'],true) || ($channel==='sms' ? !preg_match('/^09[0-9]{9}$/D',$target) : !filter_var($target,FILTER_VALIDATE_EMAIL)) || strlen($target)>254) fail(422,'شماره یا ایمیل معتبر وارد کنید.');
  limited('otp-ip:'.ip(),10,900);limited('otp-target:'.$channel.$target,4,900);limited('otp-cooldown:'.$channel.$target,1,60);
  $code=(string)random_int(100000,999999);$id=bin2hex(random_bytes(16));
  // The challenge only becomes usable after the provider accepts the send.
  sendOtp($channel,$target,$code);
  query('INSERT INTO otp_challenges(id,channel,target,code_hash,expires_at) VALUES(?,?,?,?,?)',[$id,$channel,$target,digest($id.':'.$code),time()+120]);
  out(['id'=>$id,'expires_in'=>120,'resend_after'=>60]);
 }
 if($action==='otp/verify') {
  limited('verify-ip:'.ip(),40,900);
  db()->beginTransaction();
  $c=query('SELECT * FROM otp_challenges WHERE id=? FOR UPDATE',[(string)($d['id'] ?? '')])->fetch();
  if(!$c || $c['consumed'] || (int)$c['expires_at']<=time() || (int)$c['attempts']>=5) {db()->rollBack();fail(401,'کد منقضی یا نامعتبر است.');}
  query('UPDATE otp_challenges SET attempts=attempts+1 WHERE id=?',[$c['id']]);
  if(!hash_equals($c['code_hash'],digest($c['id'].':'.(string)($d['code'] ?? '')))) {db()->commit();fail(401,'کد صحیح نیست.');}
  query('UPDATE otp_challenges SET consumed=1 WHERE id=?',[$c['id']]);
  $user=identity($c['channel'],$c['target'],[($c['channel']==='sms' ? 'phone' : 'email')=>$c['target']]);
  $result=sessionFor($user);db()->commit();out($result);
 }
 if($action==='google/create' || $action==='device/create') {
  limited('flow:'.ip(),15,900);$google=$action==='google/create';if($google) googleClient();
  $id=bin2hex(random_bytes(16));$secret=randomToken();$launch=randomToken();$code=$google ? null : strtoupper(bin2hex(random_bytes(4)));
  query('INSERT INTO auth_flows(id,kind,secret_hash,user_code,launch_hash,expires_at) VALUES(?,?,?,?,?,?)',[$id,$google ? 'google' : 'device',digest($secret),$code,$google ? digest($launch) : null,time()+300]);
  $url=$google ? env('APP_URL').'?action=google/start&id='.$id.'&launch='.$launch : env('WEB_URL').(str_contains(env('WEB_URL'),'?') ? '&' : '?').'activate='.$code;
  out(['id'=>$id,'secret'=>$secret,'user_code'=>$code,'url'=>$url,'expires_in'=>300]);
 }
 if($action==='google/start' || $action==='google/callback') {
  session_name('filmcase_oauth');session_start(['cookie_secure'=>true,'cookie_httponly'=>true,'cookie_samesite'=>'Lax','use_strict_mode'=>true]);
  $client=googleClient();
  if($action==='google/start') {
   $flow=query('SELECT * FROM auth_flows WHERE id=? AND kind=?',[(string)($_GET['id'] ?? ''),'google'])->fetch();
   if(!$flow || $flow['consumed'] || !$flow['launch_hash'] || (int)$flow['expires_at']<=time() || !hash_equals($flow['launch_hash'],digest((string)($_GET['launch'] ?? '')))) fail(401,'درخواست ورود منقضی شده است.');
   query('UPDATE auth_flows SET launch_hash=NULL WHERE id=?',[$flow['id']]);session_regenerate_id(true);
   $state=randomToken();$nonce=randomToken();$verifier=randomToken();
   $_SESSION['oauth']=['flow'=>$flow['id'],'state'=>$state,'nonce'=>$nonce,'verifier'=>$verifier,'expires'=>time()+300];
   $client->setState($state);$url=$client->createAuthUrl();
   $url.='&nonce='.urlencode($nonce).'&code_challenge_method=S256&code_challenge='.rtrim(strtr(base64_encode(hash('sha256',$verifier,true)),'+/','-_'),'=');
   header('Location: '.$url, true,302);exit;
  }
  $oauth=$_SESSION['oauth'] ?? null;unset($_SESSION['oauth']);
  if(!$oauth || $oauth['expires']<=time() || !hash_equals($oauth['state'],(string)($_GET['state'] ?? '')) || isset($_GET['error'])) fail(401,'ورود با گوگل تأیید نشد.');
  $tokens=$client->fetchAccessTokenWithAuthCode((string)($_GET['code'] ?? ''),$oauth['verifier']);
  $claims=$client->verifyIdToken((string)($tokens['id_token'] ?? ''));
  if(!$claims || !hash_equals($oauth['nonce'],(string)($claims['nonce'] ?? '')) || !($claims['email_verified'] ?? false) || empty($claims['sub'])) fail(401,'هویت گوگل تأیید نشد.');
  db()->beginTransaction();
  $flow=query('SELECT * FROM auth_flows WHERE id=? FOR UPDATE',[$oauth['flow']])->fetch();
  if(!$flow || $flow['consumed'] || $flow['user_id'] || (int)$flow['expires_at']<=time()) {db()->rollBack();fail(401,'درخواست ورود منقضی شده است.');}
  $user=identity('google',(string)$claims['sub'],['email'=>$claims['email'] ?? null,'name'=>$claims['name'] ?? 'کاربر فیلم کیس']);
  query('UPDATE auth_flows SET user_id=? WHERE id=?',[$user['id'],$flow['id']]);db()->commit();
  header('Content-Type: text/html; charset=utf-8');
  echo '<!doctype html><html lang="fa" dir="rtl"><meta name="viewport" content="width=device-width,initial-scale=1"><title>ورود به فیلم کیس</title><body style="background:#0B0B0D;color:#F5F5F7;font:20px Tahoma;padding:40px"><h1 style="color:#FF6A00">ورود تأیید شد</h1><p>به برنامه یا زبانهٔ فیلم کیس برگردید.</p></body></html>';exit;
 }
 if($action==='flow/poll') {
  limited('poll:'.ip(),150,300);db()->beginTransaction();
  $flow=query('SELECT * FROM auth_flows WHERE id=? FOR UPDATE',[(string)($d['id'] ?? '')])->fetch();
  if(!$flow || !hash_equals($flow['secret_hash'],digest((string)($d['secret'] ?? ''))) || $flow['consumed'] || (int)$flow['expires_at']<=time()) {db()->rollBack();fail(401,'درخواست ورود منقضی شده است.');}
  if(time()-(int)$flow['last_poll']<2) {db()->rollBack();fail(429,'کمی صبر کنید.');}
  query('UPDATE auth_flows SET last_poll=? WHERE id=?',[time(),$flow['id']]);
  if(!$flow['user_id']) {db()->commit();out(['status'=>'pending']);}
  query('UPDATE auth_flows SET consumed=1 WHERE id=?',[$flow['id']]);
  $user=query('SELECT * FROM users WHERE id=?',[$flow['user_id']])->fetch();$result=sessionFor($user);db()->commit();out(['status'=>'approved']+$result);
 }
 if($action==='device/info' || $action==='device/approve') {
  limited('pair:'.ip(),30,300);$user=$action==='device/approve' ? currentUser() : null;
  db()->beginTransaction();$flow=query('SELECT * FROM auth_flows WHERE user_code=? AND kind=? FOR UPDATE',[strtoupper((string)($d['code'] ?? '')),'device'])->fetch();
  if(!$flow || $flow['consumed'] || $flow['user_id'] || (int)$flow['expires_at']<=time()) {db()->rollBack();fail(404,'کد دستگاه نامعتبر یا منقضی شده است.');}
  if($user) query('UPDATE auth_flows SET user_id=? WHERE id=?',[$user['id'],$flow['id']]);
  db()->commit();out(['ok'=>true,'user_code'=>$flow['user_code'],'expires_in'=>(int)$flow['expires_at']-time()]);
 }
 if($action==='me') out(['user'=>userView(currentUser())]);
 if($action==='logout') {currentUser();query('DELETE FROM sessions WHERE token_hash=?',[digest(substr($_SERVER['HTTP_AUTHORIZATION'],7))]);out(['ok'=>true]);}
 if($action==='editorial/list' || $action==='admin/editorial/list') {
  $admin=$action==='admin/editorial/list';if($admin) currentUser(true);
  $kind=(string)($d['kind'] ?? 'news');if(!in_array($kind,['news','calendar','boxoffice'],true)) fail(422,'بخش معتبر نیست.');
  $rows=query('SELECT * FROM editorial WHERE kind=?'.($admin ? '' : " AND status='published'").' ORDER BY event_date DESC,rank_no ASC,updated_at DESC LIMIT 200',[$kind])->fetchAll();out(['items'=>$rows]);
 }
 if($action==='admin/editorial/save') {
  currentUser(true);$data=validateEditorial($d);$id=(string)($d['id'] ?? '');
  if($id==='') {$id=bin2hex(random_bytes(16));query('INSERT INTO editorial(kind,title,summary,source_url,image_url,event_date,region,rank_no,gross_usd,previous_rank,status,updated_at,id) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)',[...$data,time(),$id]);}
  else {
   $count=query('UPDATE editorial SET kind=?,title=?,summary=?,source_url=?,image_url=?,event_date=?,region=?,rank_no=?,gross_usd=?,previous_rank=?,status=?,updated_at=?,revision=revision+1 WHERE id=? AND revision=?',[...$data,time(),$id,(int)($d['revision'] ?? 0)])->rowCount();
   if($count!==1) fail(409,'این محتوا تغییر کرده است. صفحه را تازه کنید.');
  }
  out(['id'=>$id,'ok'=>true]);
 }
 if($action==='admin/editorial/delete') {currentUser(true);$deleted=query('DELETE FROM editorial WHERE id=? AND revision=?',[(string)($d['id'] ?? ''),(int)($d['revision'] ?? 0)])->rowCount();if($deleted!==1) fail(409,'محتوا تغییر کرده است؛ صفحه را تازه کنید.');out(['ok'=>true]);}
 fail(404,'مسیر پیدا نشد.');
} catch(Throwable $e) {
 if(db()->inTransaction()) db()->rollBack();
 // Never log provider responses, OTPs, OAuth codes, tokens or full query strings.
 error_log('Filmcase API error: '.get_class($e));fail(500,'عملیات انجام نشد. کمی بعد دوباره تلاش کنید.');
}
