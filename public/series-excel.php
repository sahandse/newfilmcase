<?php
declare(strict_types=1);
require __DIR__.'/_bootstrap.php';
header('Content-Type: application/json; charset=utf-8');header('Cache-Control: no-store');
ini_set('session.use_strict_mode','1');
session_set_cookie_params(['httponly'=>true,'secure'=>!empty($_SERVER['HTTPS'])&&$_SERVER['HTTPS']!=='off','samesite'=>'Lax','path'=>'/']);
session_start();
try{
    if(empty($_SESSION['admin'])){http_response_code(401);throw new RuntimeException('ابتدا وارد پنل شوید.');}
    if($_SERVER['REQUEST_METHOD']!=='POST'){http_response_code(405);throw new RuntimeException('فقط POST مجاز است.');}
    if(!hash_equals($_SESSION['csrf']??'',$_SERVER['HTTP_X_CSRF_TOKEN']??'')||empty($_SESSION['csrf'])){http_response_code(403);throw new RuntimeException('نشست معتبر نیست.');}
    $catalog=new Filmcase\Catalog(new Filmcase\Database());
    if(in_array($_POST['action']??'',['commit','review'],true)){
        $pending=$_SESSION['series_sheet']??null;
        if(!$pending||$pending['expires']<time()||!hash_equals($pending['token'],(string)($_POST['token']??'')))throw new InvalidArgumentException('پیش‌نمایش منقضی شده؛ فایل را دوباره انتخاب کنید.');
        if(($_POST['action']??'')==='review'){
            if(strlen((string)($_POST['rows']??''))>1500000)throw new InvalidArgumentException('حجم ویرایش‌ها بیش از حد است.');
            $input=json_decode((string)($_POST['rows']??''),true,512,JSON_THROW_ON_ERROR);
            if(!is_array($input)||!array_is_list($input)||!$input||count($input)>1000)throw new InvalidArgumentException('تعداد ردیف معتبر نیست.');
            $rows=[];foreach($input as $i=>$record){
                if(!is_array($record))throw new InvalidArgumentException('ردیف نامعتبر است.');
                $row=['_row'=>$i+2];foreach(Filmcase\SeriesSheet::HEADERS as $key){$value=$record[$key]??'';if(!is_scalar($value)||strlen((string)$value)>40000)throw new InvalidArgumentException('مقدار سلول معتبر نیست.');$row[$key]=trim((string)$value);}
                try{$row=Filmcase\MediaParser::filmcaseInput($row);}catch(InvalidArgumentException){}
                $rows[]=$row;
            }
            $pending['rows']=$rows;$pending['token']=bin2hex(random_bytes(24));$_SESSION['series_sheet']=$pending;
            echo Filmcase\json(['rows'=>$rows,'errors'=>Filmcase\SeriesSheet::validate($rows),'token'=>$pending['token']]);exit;
        }
        $count=Filmcase\SeriesSheet::save($catalog,$pending['series'],$pending['rows'],$pending['published']);
        unset($_SESSION['series_sheet']);echo Filmcase\json(['saved'=>$count]);exit;
    }
    unset($_SESSION['series_sheet']);
    $series=(int)($_POST['series_id']??0);
    if($catalog->getRow($series)['kind']!=='series')throw new InvalidArgumentException('شناسه سریال معتبر نیست.');
    $file=$_FILES['file']??[];
    if(($file['error']??UPLOAD_ERR_NO_FILE)!==UPLOAD_ERR_OK||($file['size']??0)>5000000)throw new InvalidArgumentException('فایل معتبر حداکثر ۵ مگابایت انتخاب کنید.');
    $rows=Filmcase\SeriesSheet::read($file['tmp_name'],strtolower(pathinfo($file['name'],PATHINFO_EXTENSION)),(string)($_POST['language']??''));
    $errors=Filmcase\SeriesSheet::validate($rows);$token=bin2hex(random_bytes(24));
    if(($_POST['action']??'')==='import'){
        if($errors){echo Filmcase\json(['errors'=>$errors,'saved'=>0]);exit;}
        $saved=Filmcase\SeriesSheet::save($catalog,$series,$rows,!empty($_POST['published']));
        echo Filmcase\json(['saved'=>$saved,'errors'=>[]]);exit;
    }
    $_SESSION['series_sheet']=['series'=>$series,'rows'=>$rows,'published'=>!empty($_POST['published']),'token'=>$token,'expires'=>time()+1800];
    echo Filmcase\json(['rows'=>$rows,'errors'=>$errors,'token'=>$token]);
}catch(Throwable $e){if(http_response_code()<400)http_response_code(422);echo Filmcase\json(['error'=>$e instanceof PDOException?'ذخیره اطلاعات انجام نشد.':$e->getMessage()]);}
