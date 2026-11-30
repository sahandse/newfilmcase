<?php
declare(strict_types=1);
namespace Filmcase;
final class MediaParser {
    public const QUALITIES = ['480','720','1080','HQ_1080','BLURAY'];
    public static function filmcaseLink(string $url): array {
        $parts=parse_url($url);
        if(!secureUrl($url)||strtolower((string)($parts['host']??''))!=='filmcase.upera.tv'||isset($parts['port'])&&$parts['port']!==443)
            throw new \InvalidArgumentException('لینک پخش و دانلود باید از دامنه filmcase.upera.tv و با HTTPS باشد.');
        return self::parse($url);
    }
    public static function filmcaseInput(array $input): array {
        $version=null;
        foreach(['stream_url','download_url'] as $key){
            $url=trim((string)($input[$key]??''));if($url==='')continue;
            $parsed=self::filmcaseLink($url);
            if($version!==null&&$version!==$parsed)throw new \InvalidArgumentException('کد نسخه در لینک پخش و دانلود یکسان نیست.');
            $version=$parsed;
        }
        if($version!==null){
            $input['language']=$version['language'];$input['quality']=$version['quality'];
            $input['code']=$version['upera_file_id'].'-'.($version['language']==='subtitled'?'11':'0').'-'.$version['quality'];
        }
        return $input;
    }
    public static function parse(string $input): array {
        $path = parse_url($input, PHP_URL_PATH);
        $name = rawurldecode(basename(is_string($path) ? $path : $input));
        if (!preg_match('/^(\d+)-(11|0)-(480|720|1080|HQ_1080|BLURAY)(?:\.(?:mp4|mkv|m3u8))?$/i', $name, $m)) throw new \InvalidArgumentException('شناسه لینک باید مانند 3086132-11-720 یا 3087506-0-720 باشد؛ کدهای ناشناخته خودکار دسته‌بندی نمی‌شوند.');
        return ['upera_file_id'=>$m[1], 'language'=>$m[2] === '11' ? 'subtitled' : 'dubbed', 'quality'=>strtoupper($m[3])];
    }
    public static function groups(array $rows): array {
        $groups = ['dubbed'=>[], 'subtitled'=>[]];
        foreach ($rows as $row) { if (isset($groups[$row['language']])) $groups[$row['language']][] = $row; }
        foreach ($groups as &$rows) usort($rows, static fn($a,$b)=>array_search($a['quality'],self::QUALITIES,true)<=>array_search($b['quality'],self::QUALITIES,true));
        return $groups;
    }
}

