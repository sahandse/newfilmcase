<?php
declare(strict_types=1);
require dirname(__DIR__).'/src/bootstrap.php';
function assertTrue(bool $ok,string $name): void {if(!$ok) throw new RuntimeException('FAILED: '.$name);echo "PASS: $name\n";}
function request(string $action,array $data = [],?string $token = null): array {
 $c=curl_init('http://127.0.0.1:8081/index.php?action='.$action);
 curl_setopt_array($c,[CURLOPT_POST=>true,CURLOPT_RETURNTRANSFER=>true,CURLOPT_POSTFIELDS=>json_encode($data),CURLOPT_HTTPHEADER=>[
  'Content-Type: application/json',...($token ? ['Authorization: Bearer '.$token] : [])]]);
 $body=curl_exec($c);$status=curl_getinfo($c,CURLINFO_RESPONSE_CODE);curl_close($c);
 $json=json_decode((string)$body,true);assertTrue(is_array($json),'JSON response '.$action);
 return [$status,$json];
}
function challenge(string $id,string $code): void {
 query('INSERT INTO otp_challenges(id,channel,target,code_hash,expires_at) VALUES(?,?,?,?,?)',[$id,'sms','09123456789',digest($id.':'.$code),time()+120]);
}
[$status]=request('otp/request',['channel'=>'sms','target'=>'bad']);assertTrue($status===422,'invalid phone rejected');
[$status]=request('otp/request',['channel'=>'sms','target'=>'09123456789']);assertTrue($status===503,'missing SMS provider fails closed');
challenge('correct','654321');
[$status,$login]=request('otp/verify',['id'=>'correct','code'=>'654321']);assertTrue($status===200 && strlen($login['token'] ?? '')===64,'OTP creates session');$token=$login['token'];
[$status]=request('otp/verify',['id'=>'correct','code'=>'654321']);assertTrue($status===401,'OTP replay rejected');
challenge('limited','654321');for($i=0;$i<5;$i++) request('otp/verify',['id'=>'limited','code'=>'000000']);
[$status]=request('otp/verify',['id'=>'limited','code'=>'654321']);assertTrue($status===401,'attempt limit enforced');
[$status]=request('admin/editorial/list',['kind'=>'news'],$token);assertTrue($status===403,'non-admin rejected');
[$status,$flow]=request('device/create');assertTrue($status===200,'device flow created');
[$status,$pending]=request('flow/poll',['id'=>$flow['id'],'secret'=>$flow['secret']]);assertTrue($pending['status']==='pending','device initially pending');
[$status]=request('device/approve',['code'=>$flow['user_code']]);assertTrue($status===401,'pairing requires authenticated account');
[$status]=request('device/approve',['code'=>$flow['user_code']],$token);assertTrue($status===200,'authenticated pairing approved');
query('UPDATE auth_flows SET last_poll=0 WHERE id=?',[$flow['id']]);
[$status,$paired]=request('flow/poll',['id'=>$flow['id'],'secret'=>$flow['secret']]);assertTrue($status===200 && $paired['status']==='approved','TV receives its own session');
[$status]=request('flow/poll',['id'=>$flow['id'],'secret'=>$flow['secret']]);assertTrue($status===401,'pair flow single-use');
query('UPDATE users SET is_admin=1 WHERE id=?',[$login['user']['id']]);
$draft=['kind'=>'news','title'=>'خبر تست','summary'=>'خلاصه تست','source_url'=>'https://www.imdb.com/news/movie','status'=>'draft'];
[$status,$saved]=request('admin/editorial/save',$draft,$token);assertTrue($status===200,'admin creates draft');
[$status,$public]=request('editorial/list',['kind'=>'news']);assertTrue(count($public['items'])===0,'draft hidden publicly');
[$status]=request('admin/editorial/save',$draft+['id'=>$saved['id'],'revision'=>99],$token);assertTrue($status===409,'stale edit rejected');
$published=array_replace($draft,['id'=>$saved['id'],'revision'=>1,'status'=>'published']);
[$status]=request('admin/editorial/save',$published,$token);assertTrue($status===200,'admin publishes');
[$status,$public]=request('editorial/list',['kind'=>'news']);assertTrue(count($public['items'])===1,'published news visible');
[$status]=request('logout',[],$token);assertTrue($status===200,'logout revokes session');
[$status]=request('me',[],$token);assertTrue($status===401,'revoked session rejected');
echo "All backend integration checks passed.\n";
