<?php
declare(strict_types=1);
namespace Filmcase;

/** A shared, validated home layout. Never stores copies of catalog records. */
final class HomeLayout {
    public function __construct(private Catalog $catalog) {}
    public function configuration(): array {
        return $this->catalog->db->setting('home_layout', [
            'sections'=>[
                ['id'=>'movies','title'=>'تازه‌ترین فیلم‌ها','enabled'=>true,'filters'=>['kind'=>'movie'],'limit'=>12],
                ['id'=>'series','title'=>'تازه‌ترین سریال‌ها','enabled'=>true,'filters'=>['kind'=>'series'],'limit'=>12],
                ['id'=>'episodes','title'=>'قسمت‌های جدید','enabled'=>true,'filters'=>['kind'=>'episode','sort'=>'updated'],'limit'=>12],
                ['id'=>'dubbed','title'=>'دوبله فارسی','enabled'=>true,'filters'=>['language'=>'dubbed'],'limit'=>12],
                ['id'=>'subtitled','title'=>'زیرنویس فارسی','enabled'=>true,'filters'=>['language'=>'subtitled'],'limit'=>12],
            ], 'slides'=>[], 'automatic_slides'=>true,
        ]);
    }
    public function save(array $input): array {
        $sections=$input['sections']??[];$slides=$input['slides']??[];
        if(!is_array($sections)||!array_is_list($sections)||count($sections)>20||!is_array($slides)||!array_is_list($slides)||count($slides)>20)throw new \InvalidArgumentException('حداکثر ۲۰ بخش و اسلایدر مجاز است.');
        $normalized=[];$keys=[];
        foreach($sections as $section){
            if(!is_array($section))throw new \InvalidArgumentException('بخش صفحه معتبر نیست.');
            $id=(string)($section['id']??'');$title=trim((string)($section['title']??''));
            if(!preg_match('/^[a-zA-Z0-9_-]{1,60}$/',$id)||isset($keys[$id])||$title===''||strlen($title)>300)throw new \InvalidArgumentException('عنوان یا شناسه بخش معتبر نیست یا تکراری است.');
            $keys[$id]=true;$filters=[];
            $raw=$section['filters']??[];if(!is_array($raw))throw new \InvalidArgumentException('فیلتر معتبر نیست.');
            foreach(['kind','genre','country','year','language','access','sort']as$key){
                if(!isset($raw[$key])||$raw[$key]==='')continue;
                if(!is_string($raw[$key])||strlen($raw[$key])>160)throw new \InvalidArgumentException('فیلتر معتبر نیست.');
                $filters[$key]=trim($raw[$key]);
            }
            foreach(['kind'=>['movie','series','episode'],'language'=>['dubbed','subtitled'],'access'=>['free','paid'],'sort'=>['latest','updated','rating','year']]as$key=>$allowed)if(isset($filters[$key])&&!in_array($filters[$key],$allowed,true))throw new \InvalidArgumentException('مقدار فیلتر معتبر نیست.');
            if(isset($filters['year'])&&!preg_match('/^\d{4}$/',$filters['year']))throw new \InvalidArgumentException('سال معتبر نیست.');
            $limit=filter_var($section['limit']??12,FILTER_VALIDATE_INT);
            if($limit===false||$limit<1||$limit>48)throw new \InvalidArgumentException('تعداد آثار باید بین ۱ تا ۴۸ باشد.');
            $ids=$this->ids($section['title_ids']??[]);
            $normalized[]=['id'=>$id,'title'=>$title,'enabled'=>($section['enabled']??true)===true,'filters'=>$filters,'limit'=>$limit,'title_ids'=>$ids];
        }
        $normalizedSlides=[];
        foreach($slides as$slide){
            if(!is_array($slide))throw new \InvalidArgumentException('اسلایدر معتبر نیست.');
            $id=filter_var($slide['title_id']??null,FILTER_VALIDATE_INT);if(!$id||$id<1)throw new \InvalidArgumentException('شناسه اثر اسلایدر معتبر نیست.');
            $entry=['title_id'=>$id,'enabled'=>($slide['enabled']??true)===true];
            foreach(['image_mobile','image_web','image_tv']as$key){$value=trim((string)($slide[$key]??''));if($value!==''&&!secureUrl($value))throw new \InvalidArgumentException('نشانی تصویر معتبر نیست.');$entry[$key]=$value?:null;}
            foreach(['starts_at','ends_at']as$key){$value=(string)($slide[$key]??'');if($value!==''&&(!preg_match('/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:Z|[+-]\d{2}:\d{2})$/',$value)||strtotime($value)===false))throw new \InvalidArgumentException('تاریخ اسلایدر معتبر نیست.');$entry[$key]=$value?:null;}
            if($entry['starts_at']&&$entry['ends_at']&&strtotime($entry['starts_at'])>=strtotime($entry['ends_at']))throw new \InvalidArgumentException('پایان نمایش باید بعد از شروع باشد.');
            $normalizedSlides[]=$entry;
        }
        $result=['sections'=>$normalized,'slides'=>$normalizedSlides,'automatic_slides'=>($input['automatic_slides']??false)===true];
        $this->catalog->db->set('home_layout',$result);return $result;
    }
    private function ids(mixed $raw): array {
        if(!is_array($raw)||!array_is_list($raw)||count($raw)>48)throw new \InvalidArgumentException('فهرست آثار معتبر نیست.');
        $out=[];foreach($raw as$id){$n=filter_var($id,FILTER_VALIDATE_INT);if(!$n||$n<1)throw new \InvalidArgumentException('شناسه اثر معتبر نیست.');$out[$n]=$n;}return array_values($out);
    }
    private function selected(array $ids,int $limit): array {
        $items=[];$seen=[];
        foreach($ids as$id){
            try{$item=$this->catalog->detail($id);}catch(\OutOfBoundsException){continue;}
            if(isset($seen[$item['id']]))continue;$seen[$item['id']]=true;
            // Return the same public presentation as catalog; never admin/raw data.
            unset($item['sources'],$item['raw']);$items[]=$item;if(count($items)>=$limit)break;
        }return $items;
    }
    public function feed(?int $now=null): array {
        $now??=time();$config=$this->configuration();$sections=[];
        foreach($config['sections']as$section){
            if(!$section['enabled'])continue;$filters=$section['filters'];$kind=$filters['kind']??'';
            $ids=$section['title_ids']??[];
            $items=$ids?$this->selected($ids,$section['limit']):$this->catalog->list($kind,'',1,false,[...$filters,'limit'=>$section['limit']])['items'];
            if(!$items)continue;
            $sections[]=['id'=>$section['id'],'title'=>$section['title'],'kind'=>$kind,'filters'=>$filters,'items'=>$items,'curated'=>(bool)$ids];
        }
        $slides=[];
        foreach($config['slides']as$slide){
            if(!$slide['enabled']||(!empty($slide['starts_at'])&&strtotime($slide['starts_at'])>$now)||(!empty($slide['ends_at'])&&strtotime($slide['ends_at'])<=$now))continue;
            $items=$this->selected([$slide['title_id']],1);if(!$items)continue;
            $slides[]=['item'=>$items[0],'image_mobile'=>$slide['image_mobile'],'image_web'=>$slide['image_web'],'image_tv'=>$slide['image_tv']];
        }
        if(!$slides&&$config['automatic_slides'])foreach($this->catalog->list('','',1,false,['limit'=>5])['items']as$item)$slides[]=['item'=>$item,'image_mobile'=>null,'image_web'=>null,'image_tv'=>null];
        return ['sections'=>$sections,'slides'=>$slides];
    }
}
