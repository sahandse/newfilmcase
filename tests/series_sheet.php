<?php
require dirname(__DIR__).'/app/bootstrap.php';
use Filmcase\{Database,Catalog,SeriesSheet};
function check(bool $ok,string $message): void {if(!$ok)throw new RuntimeException($message);echo "PASS: $message\n";}
$db=new Database(['dsn'=>'sqlite::memory:']);$db->migrate();$catalog=new Catalog($db);
$series=$catalog->fromOmdb(['fields'=>['imdbID'=>'tt1234567','Type'=>'series','Title'=>'Test series','Year'=>'2026']]);
$path=dirname(__DIR__).'/storage/sheet-test-'.bin2hex(random_bytes(6)).'.xlsx';
try {
    file_put_contents($path,implode(',',SeriesSheet::HEADERS)."\n1,1,عنوان قسمت,dubbed,720,https://filmcase.upera.tv/3087506-0-720.mp4,,,,\n1,1,عنوان قسمت,subtitled,1080,,https://filmcase.upera.tv/3086132-11-1080.mkv,,,\n");
    $rows=SeriesSheet::read($path,'csv');
    check(count($rows)===2&&!SeriesSheet::validate($rows),'CSV parses Persian and separate language versions');
    SeriesSheet::save($catalog,$series,$rows,false);SeriesSheet::save($catalog,$series,$rows,false);
    check((int)$db->run("SELECT COUNT(*) FROM titles WHERE kind='episode'")->fetchColumn()===1,'Repeated import does not duplicate episodes');
    check((int)$db->run('SELECT COUNT(*) FROM media')->fetchColumn()===2,'Repeated import does not duplicate versions');
    foreach(['https://example.com/3086132-11-720','https://filmcase.upera.tv.evil.test/3086132-11-720','https://filmcase.upera.tv@evil.test/3086132-11-720','http://filmcase.upera.tv/3086132-11-720','https://filmcase.upera.tv/3086132-22-720','https://filmcase.upera.tv:444/3086132-11-720'] as $url){
        $invalidLink=$rows[0];$invalidLink['stream_url']=$url;
        check((bool)SeriesSheet::validate([$invalidLink]),'Reject disallowed domain, scheme, port or language code: '.$url);
    }
    $overridden=$rows[0];$overridden['language']='subtitled';$overridden['quality']='1080';
    $actual=Filmcase\MediaParser::filmcaseInput($overridden);
    check($actual['language']==='dubbed'&&$actual['quality']==='720'&&$actual['code']==='3087506-0-720','Actual Link determines language, quality and file identity');
    $mismatch=$rows[0];$mismatch['download_url']='https://filmcase.upera.tv/3086132-11-720';
    check((bool)SeriesSheet::validate([$mismatch]),'Different stream and download versions rejected');
    check($catalog->detail($series,true)['episodes'][0]['availability']['versions']===2,'Season manager gets actual episode version counts');
    check((int)$db->run("SELECT published FROM titles WHERE kind='episode'")->fetchColumn()===0,'New episodes default to draft');
    $bad=$rows;$bad[0]['stream_url']='javascript:alert(1)';
    check(count(SeriesSheet::validate($bad))>0,'Unsafe links are rejected');
    check(count(SeriesSheet::validate([$rows[0],$rows[0]]))>0,'Duplicate versions in a file are rejected');
    file_put_contents($path,"Episode,Title,Link,Size\nS1E1,720p WEB-DL,https://filmcase.upera.tv/3086132-11-720.mp4,450 MB\ns02e03,1080p HQ,https://filmcase.upera.tv/3086133-11-HQ_1080.mkv,1.2 GB\n");
    $compact=SeriesSheet::read($path,'csv','subtitled');
    check($compact[0]['season']==='1'&&$compact[0]['episode']==='1'&&$compact[1]['season']==='02'&&$compact[1]['episode']==='03','Episode S/E maps to season and episode');
    check($compact[0]['quality']==='720'&&$compact[1]['quality']==='HQ_1080','Title maps to quality rather than episode title');
    check($compact[0]['stream_url']===$compact[0]['download_url']&&$compact[0]['size_label']==='450 MB','Link serves play and download; Size is preserved');
    check(!SeriesSheet::validate($compact),'Four-column format validates');
    SeriesSheet::save($catalog,$series,[$compact[0]],false);
    check($db->run("SELECT size_label FROM media WHERE language='subtitled' AND quality='720'")->fetchColumn()==='450 MB','Compact file size persists with its version');
    $invalid=$compact;$invalid[0]['season']='';check((bool)SeriesSheet::validate($invalid),'Malformed episode codes rejected');
    check(!SeriesSheet::validate(SeriesSheet::read($path,'csv')),'Language is derived from Link without a fallback');
    file_put_contents($path,"Episode,Title,Link,Size\nS1E1,720p زیرنویس چسبیده,https://filmcase.upera.tv/3086132-11-720.mp4,450 MB\nS1E1,720p دوبله فارسی,https://filmcase.upera.tv/3087506-0-720.mp4,500 MB\n");
    $mixed=SeriesSheet::read($path,'csv','dubbed');
    check($mixed[0]['language']==='subtitled'&&$mixed[1]['language']==='dubbed'&&!SeriesSheet::validate($mixed),'Title detects mixed Persian languages and overrides fallback');
    file_put_contents($path,"Episode,Title,Link,Size\nS1E1,1080p HardSub,https://filmcase.upera.tv/3086132-11-720.mp4,1 GB\nS1E2,720p Dubbed,https://filmcase.upera.tv/3087506-0-720.mp4,500 MB\n");
    $english=SeriesSheet::read($path,'csv');
    check($english[0]['language']==='subtitled'&&$english[1]['language']==='dubbed','English Title labels detect language without a fallback');
    file_put_contents($path,"Episode,Title,Link,Size\nS1E1,720p دوبله زیرنویس,https://filmcase.upera.tv/3087506-0-720.mp4,450 MB\n");
    check(SeriesSheet::read($path,'csv')[0]['language']==='dubbed','Link code overrides ambiguous Title');
    // Restore the original version count before rollback tests.
    $db->run("DELETE FROM media WHERE language='subtitled' AND quality='720'");
    unlink($path);
    $xlsx=new ZipArchive();$xlsx->open($path,ZipArchive::CREATE);
    $xml='<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>';
    foreach([SeriesSheet::HEADERS,array_map(fn($h)=>$rows[0][$h]??'',SeriesSheet::HEADERS)] as $i=>$row){
        $xml.='<row r="'.($i+1).'">';foreach($row as $j=>$value)$xml.='<c r="'.chr(65+$j).($i+1).'" t="inlineStr"><is><t>'.htmlspecialchars($value,ENT_XML1).'</t></is></c>';$xml.='</row>';
    }
    $xml.='</sheetData></worksheet>';$xlsx->addFromString('xl/worksheets/sheet1.xml',$xml);$xlsx->close();
    $parsed=SeriesSheet::read($path,'xlsx');
    check(count($parsed)===1&&$parsed[0]['title']==='عنوان قسمت','XLSX inline strings parse correctly');
    unlink($path);$xlsx->open($path,ZipArchive::CREATE);$xlsx->addFromString('xl/worksheets/sheet1.xml',str_replace('<is><t>720</t></is>','<f>1+1</f><v>2</v>',$xml));$xlsx->close();
    try{SeriesSheet::read($path,'xlsx');throw new RuntimeException('Formula accepted');}catch(InvalidArgumentException){echo "PASS: XLSX formulas rejected\n";}
    // Force a failure after an earlier valid row to verify transaction rollback.
    $rollback=$rows;$rollback[0]['episode']='2';$rollback[1]['episode']='3';
    $db->pdo->exec("CREATE TRIGGER fail_excel BEFORE INSERT ON media WHEN NEW.quality='1080' BEGIN SELECT RAISE(ABORT,'forced failure'); END");
    try{SeriesSheet::save($catalog,$series,$rollback,false);}catch(PDOException){}
    check((int)$db->run("SELECT COUNT(*) FROM titles WHERE kind='episode'")->fetchColumn()===1,'Failed batch rolls back episodes and versions');
} finally {unlink($path);}
