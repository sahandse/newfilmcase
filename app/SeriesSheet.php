<?php
declare(strict_types=1);
namespace Filmcase;

/** Bounded XLSX/CSV reader. Never evaluates spreadsheet formulas. */
final class SeriesSheet {
    public const HEADERS = ['season','episode','title','language','quality','stream_url','download_url','purchase_url','access_mode','size_label'];
    public static function read(string $path,string $extension,string $language=''): array {
        $rows=[];
        if($extension==='csv'){
            $f=fopen($path,'r');
            try{while(($r=fgetcsv($f,0,',','"',''))!==false){$rows[]=$r;if(count($rows)>1001)throw new \InvalidArgumentException('حداکثر ۱۰۰۰ ردیف مجاز است.');}}finally{fclose($f);}
        }elseif($extension==='xlsx'){
            if(!class_exists(\ZipArchive::class))throw new \RuntimeException('افزونه ZIP در PHP لازم است.');
            $zip=new \ZipArchive();if($zip->open($path)!==true)throw new \InvalidArgumentException('فایل XLSX معتبر نیست.');
            try{
                $total=0;for($i=0;$i<$zip->numFiles;$i++){$total+=$zip->statIndex($i)['size'];if($total>20000000||$zip->numFiles>500)throw new \InvalidArgumentException('فایل اکسل بیش از حد بزرگ است.');}
                $strings=[];$shared=$zip->getFromName('xl/sharedStrings.xml');
                if($shared!==false)foreach(self::xml($shared)->xpath('//*[local-name()="si"]') as $si)$strings[]=implode('',array_map('strval',$si->xpath('.//*[local-name()="t"]')));
                $sheet=$zip->getFromName('xl/worksheets/sheet1.xml');
                if($sheet===false)throw new \InvalidArgumentException('برگه اول اکسل پیدا نشد.');
                foreach(self::xml($sheet)->xpath('//*[local-name()="sheetData"]/*[local-name()="row"]') as $row){
                    $cells=[];
                    foreach($row->xpath('./*[local-name()="c"]') as $c){
                        if($c->xpath('./*[local-name()="f"]'))throw new \InvalidArgumentException('فرمول مجاز نیست؛ سلول‌ها را به مقدار ثابت تبدیل کنید.');
                        preg_match('/^([A-Z]+)[0-9]+$/',(string)$c['r'],$m);$col=0;
                        foreach(str_split($m[1]??'A') as $ch)$col=$col*26+ord($ch)-64;
                        if($col>30)throw new \InvalidArgumentException('تعداد ستون‌ها بیش از حد است.');
                        $v=(string)($c->xpath('./*[local-name()="v"]')[0]??'');
                        if((string)$c['t']==='s')$v=$strings[(int)$v]??'';
                        if((string)$c['t']==='inlineStr')$v=implode('',array_map('strval',$c->xpath('.//*[local-name()="t"]')));
                        $cells[$col-1]=$v;
                    }
                    $r=array_fill(0,$cells?max(array_keys($cells))+1:0,'');foreach($cells as $k=>$v)$r[$k]=$v;$rows[]=$r;
                    if(count($rows)>1001)throw new \InvalidArgumentException('حداکثر ۱۰۰۰ ردیف مجاز است.');
                }
            }finally{$zip->close();}
        }else throw new \InvalidArgumentException('فقط XLSX یا CSV پذیرفته می‌شود.');
        $headers=array_map(static fn($s)=>strtolower(trim(ltrim((string)$s,"\xEF\xBB\xBF"))),array_shift($rows)??[]);
        if(count($headers)!==count(array_unique($headers)))throw new \InvalidArgumentException('ستون تکراری در سرستون وجود دارد.');
        $compact=in_array('link',$headers,true);
        foreach($compact?['episode','title','link','size']:['season','episode','title','language','quality'] as $h)if(!in_array($h,$headers,true))throw new \InvalidArgumentException('ستون لازم: '.$h);
        $out=[];foreach($rows as $i=>$r){
            if(!array_filter($r,static fn($v)=>trim((string)$v)!==''))continue;
            $item=[];foreach($headers as $k=>$h)$item[$h]=trim((string)($r[$k]??''));
            if($compact){
                $code=$item['episode'];$match=[];
                preg_match('/^S([0-9]{1,4})E([0-9]{1,4})$/i',$code,$match);
                $label=$item['title'];$quality=strtoupper($label);
                $languageText=preg_replace('/بدون[\s‌]*زیر[\s‌]*نویس/u','',$label);
                $sub=(bool)preg_match('/زیر[\s‌]*نویس|\b(?:sub|subbed|subtitled|hardsub|softsub|hard[ ._-]+sub|soft[ ._-]+sub)\b/iu',$languageText);
                $dub=(bool)preg_match('/دوبله|\b(?:dub|dubbed)\b/iu',$languageText);
                $rowLanguage=$sub&&$dub?'ambiguous':($sub?'subtitled':($dub?'dubbed':$language));
                if(preg_match('/BLU[ ._-]?RAY/i',$label))$quality='BLURAY';
                elseif(preg_match('/(?:HQ[ ._-]*1080p?|1080p?[ ._-]*HQ)/i',$label))$quality='HQ_1080';
                elseif(preg_match_all('/(?<![0-9])(480|720|1080)p?(?![0-9])/i',$label,$res)&&count(array_unique($res[1]))===1)$quality=$res[1][0];
                $item=['season'=>$match[1]??'','episode'=>$match[2]??'','title'=>isset($match[1])?'فصل '.(int)$match[1].' قسمت '.(int)$match[2]:$code,
                    'episode_code'=>$code,'quality_label'=>$label,'quality'=>$quality,'language'=>$rowLanguage,
                    'stream_url'=>$item['link'],'download_url'=>$item['link'],'size_label'=>$item['size'],'access_mode'=>'free'];
            }
            try{$item=MediaParser::filmcaseInput($item);}catch(\InvalidArgumentException){}
            $item['_row']=$i+2;$out[]=$item;
        }
        if(!$out)throw new \InvalidArgumentException('فایل فاقد ردیف داده است.');
        return $out;
    }
    private static function xml(string $text): \SimpleXMLElement {
        if(stripos($text,'<!DOCTYPE')!==false||stripos($text,'<!ENTITY')!==false)throw new \InvalidArgumentException('ساختار XML مجاز نیست.');
        $xml=@simplexml_load_string($text,\SimpleXMLElement::class,LIBXML_NONET);
        if($xml===false)throw new \InvalidArgumentException('XML فایل اکسل معتبر نیست.');
        return $xml;
    }
    public static function validate(array $rows): array {
        $errors=[];$seen=[];
        foreach($rows as $r){
            $error='';$linkError='';
            try{$r=MediaParser::filmcaseInput($r);}catch(\InvalidArgumentException $e){$linkError=$e->getMessage();}
            foreach(['season','episode'] as $k)if(!preg_match('/^[0-9]{1,4}$/',$r[$k]??'')||(int)$r[$k]<($k==='episode'?1:0))$error='شماره فصل یا قسمت معتبر نیست.';
            if(($r['title']??'')===''||strlen($r['title'])>2000)$error='عنوان قسمت لازم است (حداکثر ۲۰۰۰ بایت).';
            if(!in_array($r['language']??'',['dubbed','subtitled'],true))$error=($r['language']??'')==='ambiguous'?'در Title هم دوبله و هم زیرنویس نوشته شده؛ نوع نسخه را مشخص کنید.':'زبان از Title مشخص نیست؛ زبان جایگزین را در فرم انتخاب کنید.';
            if(!in_array($r['quality']??'',['480','720','1080','HQ_1080','BLURAY'],true))$error='کیفیت معتبر نیست.';
            $access=$r['access_mode']??'';$access=$access===''?'free':$access;
            if(!in_array($access,['free','paid'],true))$error='access_mode باید free یا paid باشد.';
            foreach(['stream_url','download_url','purchase_url'] as $k)if(!empty($r[$k])&&!secureUrl($r[$k]))$error='نشانی لینک باید HTTPS معتبر باشد.';
            if($access==='free'&&empty($r['stream_url'])&&empty($r['download_url']))$error='لینک پخش یا دانلود لازم است.';
            if($access==='paid'&&empty($r['purchase_url']))$error='لینک خرید لازم است.';
            $key=(int)($r['season']??0).':'.(int)($r['episode']??0).':'.($r['language']??'').':'.($r['quality']??'');
            if(isset($seen[$key]))$error='نسخه تکراری فصل/قسمت/زبان/کیفیت در فایل.';$seen[$key]=true;
            if($linkError)$error=$linkError;
            if($error)$errors[]=['row'=>$r['_row'],'error'=>$error];
        }
        return $errors;
    }
    public static function save(Catalog $catalog,int $series,array $rows,bool $published): int {
        $db=$catalog->db;if($catalog->getRow($series)['kind']!=='series')throw new \InvalidArgumentException('یک سریال انتخاب کنید.');
        if(self::validate($rows))throw new \InvalidArgumentException('ابتدا خطاهای فایل را اصلاح کنید.');
        $db->pdo->beginTransaction();
        try{
            foreach($rows as $r){
                $r=MediaParser::filmcaseInput($r);
                $old=$db->run('SELECT id FROM titles WHERE parent_id=? AND season_no=? AND episode_no=?',[$series,(int)$r['season'],(int)$r['episode']])->fetch();
                if($old)$id=(int)$old['id'];
                else{
                    $db->run('INSERT INTO titles(identity_key,kind,parent_id,season_no,episode_no,title,published,payload,updated_at) VALUES(?,?,?,?,?,?,?,?,?)',['episode:'.$series.':'.(int)$r['season'].':'.(int)$r['episode'],'episode',$series,(int)$r['season'],(int)$r['episode'],$r['title'],$published?1:0,'{}',gmdate(DATE_ATOM)]);
                    $id=(int)$db->pdo->lastInsertId();
                }
                // Existing episode metadata and publication are preserved.
                $catalog->media($id,array_replace($r,['code'=>$r['code']??('0-'.($r['language']==='dubbed'?'0':'11').'-'.$r['quality']),'access_mode'=>($r['access_mode']??'')?:'free']));
            }
            $db->pdo->commit();return count($rows);
        }catch(\Throwable $e){$db->pdo->rollBack();throw $e;}
    }
}
