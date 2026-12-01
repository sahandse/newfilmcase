<?php
declare(strict_types=1);
require dirname(__DIR__).'/app/bootstrap.php';
use Filmcase\{Database,Catalog,HomeLayout};
function check(bool $ok,string $label):void {if(!$ok)throw new RuntimeException($label);echo "PASS: $label\n";}
function rejects(callable $fn,string $label):void {try{$fn();}catch(InvalidArgumentException){check(true,$label);return;}throw new RuntimeException($label);}
$db=new Database(['dsn'=>'sqlite::memory:']);$db->migrate();$catalog=new Catalog($db);$layout=new HomeLayout($catalog);
check($layout->feed()===['sections'=>[],'slides'=>[]],'empty catalog produces no invented rows or slides');
$movie=$catalog->upsert(['id'=>'home-test','type'=>'movie','name'=>'Home unit test','traffic'=>1]);
$hidden=$catalog->upsert(['id'=>'home-hidden','type'=>'movie','name'=>'Hidden unit test','traffic'=>1]);$db->run('UPDATE titles SET published=0 WHERE id=?',[$hidden]);
$catalog->media($movie,['code'=>'1-0-720','access_mode'=>'paid','purchase_url'=>'https://example.test/buy','stream_url'=>'https://example.test/private.mp4']);
$section=['id'=>'selection','title'=>'انتخاب مدیر','enabled'=>true,'filters'=>[],'limit'=>12,'title_ids'=>[$hidden,$movie,$movie,99999]];
$config=['sections'=>[$section], 'slides'=>[['title_id'=>$movie,'image_mobile'=>'https://example.test/mobile.jpg','starts_at'=>'2026-12-01T10:00:00Z','ends_at'=>'2026-12-02T10:00:00Z']], 'automatic_slides'=>false];
$layout->save($config);$feed=$layout->feed(strtotime('2026-12-01T12:00:00Z'));
check($feed['sections'][0]['title']==='انتخاب مدیر'&&array_column($feed['sections'][0]['items'],'id')===[$movie],'manual selection preserves order and omits hidden/missing/duplicate titles');
check($feed['sections'][0]['items'][0]['groups']['dubbed'][0]['stream_url']===null,'curation never exposes paid stream URLs');
check(count($feed['slides'])===1&&$feed['slides'][0]['image_mobile']==='https://example.test/mobile.jpg','active scheduled slide uses actual title and platform image');
check($layout->feed(strtotime('2026-12-03T12:00:00Z'))['slides']===[],'expired slides stay absent when automatic slides are disabled');
$disabled=$config;$disabled['sections'][0]['enabled']=false;$layout->save($disabled);check($layout->feed()['sections']===[],'admin can hide sections');
$filtered=$config;$filtered['sections']=[['id'=>'no-match','title'=>'Nothing','filters'=>['country'=>'No matching country'],'limit'=>4]];$layout->save($filtered);check($layout->feed()['sections']===[],'empty filtered section is not rendered');
$bad=$config;$bad['slides'][0]['image_mobile']='javascript:alert(1)';rejects(fn()=>$layout->save($bad),'reject unsafe slide images');
$bad=$config;$bad['sections'][]=$section;rejects(fn()=>$layout->save($bad),'reject duplicate section identifiers');
$bad=$config;$bad['sections'][0]['limit']=1000;rejects(fn()=>$layout->save($bad),'bound per-section size');
$bad=$config;$bad['sections'][0]['filters']=['sort'=>'views'];rejects(fn()=>$layout->save($bad),'unsupported popularity sort is never fabricated');
$layout->save($config);$before=$layout->configuration();rejects(fn()=>$layout->save($bad),'invalid edit is rejected before storage');check($layout->configuration()===$before,'rejected layout preserves prior configuration');
echo "Home layout tests passed.\n";
