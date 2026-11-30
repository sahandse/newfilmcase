<?php
declare(strict_types=1);
namespace Filmcase;
final class Importer {
    public function __construct(private Catalog $catalog,private Upera $upera,private Omdb $omdb) {}
    private function logged(string $operation, callable $work): array {
        $db=$this->catalog->db; $db->run('INSERT INTO sync_runs(started_at,operation,status,message) VALUES(?,?,?,?)',[gmdate(DATE_ATOM),$operation,'running','']);$id=(int)$db->pdo->lastInsertId();
        try { $out=$work();$db->run('UPDATE sync_runs SET status=?,message=? WHERE id=?',['success',json($out),$id]);return $out; }
        catch(\Throwable $e){$db->run('UPDATE sync_runs SET status=?,message=? WHERE id=?',['error',$e->getMessage(),$id]);throw $e;}
    }
    public function resolveImdb(string $imdb): array {
        $imdb=trim($imdb);if(!preg_match('/^tt\d{7,10}$/',$imdb))throw new \InvalidArgumentException('IMDb ID باید مانند tt33043892 باشد.');
        return $this->logged('imdb:'.$imdb,function()use($imdb){$data=$this->omdb->lookup(['i'=>$imdb]);$id=$this->catalog->fromOmdb($data);return ['id'=>$id,'title'=>$this->catalog->detail($id,true)];});
    }
    public function discoverImdb(int $id,int $traffic): array {
        $root=$this->catalog->getRow($id);$id=(int)$root['id'];$imdb=$root['imdb_id'];
        if(!$imdb || !in_array($root['kind'],['movie','series'],true))throw new \InvalidArgumentException('اثر اصلی و IMDb ID لازم است.');
        return $this->logged('match:'.$imdb.':'.$traffic,function()use($root,$id,$imdb,$traffic){
            $data=$this->upera->byImdb($imdb,$traffic);$rows=Upera::records($data,'all_titles');$saved=0;$warnings=[];
            foreach($rows as$r){try{
                // Never trust the search filter alone: compare the actual returned IMDb ID.
                if(($r['imdb']??$r['imdb_id']??null)!==$imdb)throw new \RuntimeException('نتیجه با IMDb درخواستی مطابقت ندارد.');
                if($root['kind']==='movie'){
                    if(($r['type']??'')!=='movie')throw new \RuntimeException('نوع نتیجه با فیلم مطابقت ندارد.');
                    $this->catalog->upsert($r,$data['cdn']??[]);$saved++;
                }elseif(($r['type']??'')==='series'){$this->catalog->upsert($r,$data['cdn']??[]);$saved++;}
                elseif(($r['type']??'')==='episode'){
                    $sid=(string)($r['series_id']??'');if(!$sid)throw new \RuntimeException('شناسه سریال در نتیجه Upera موجود نیست.');
                    $parent=$this->catalog->upsert(['id'=>$sid,'type'=>'series','imdb'=>$imdb,'name'=>$r['series_name']??$root['title'],'name_fa'=>$r['series_name_fa']??'','year'=>$root['year'],'owner'=>$r['owner']??'','traffic'=>$r['traffic']??$traffic],$data['cdn']??[]);
                    $r['name']=$r['old_name']??$r['name'];$r['name_fa']=$r['old_name_fa']??$r['name_fa']??'';
                    $this->catalog->upsert($r,$data['cdn']??[],$parent);$saved++;
                }else throw new \RuntimeException('نوع نتیجه Upera ناشناخته است.');
            }catch(\Throwable $e){$warnings[]=['provider_id'=>$r['id']??null,'message'=>$e->getMessage()];}}
            return ['matched'=>$saved,'warnings'=>$warnings,'title'=>$this->catalog->detail($id,true)];
        });
    }
    public function importPlan(int $id): array {
        $r=$this->catalog->getRow($id);$id=(int)$r['id'];$tasks=[];
        foreach($this->catalog->db->run('SELECT provider_id,traffic FROM sources WHERE title_id=?',[$id])->fetchAll()as$s){
            if(in_array($r['kind'],['movie','series'],true))$tasks[]=['action'=>'detail','kind'=>$r['kind'],'provider_id'=>$s['provider_id'],'label'=>'اطلاعات Upera و قسمت‌ها'];
            if($r['kind']==='movie'&&(int)$s['traffic']===1)$tasks[]=['action'=>'links','kind'=>'movie','provider_id'=>$s['provider_id'],'label'=>'لینک‌های فیلم'];
        }
        foreach($this->catalog->db->run('SELECT id,season_no,episode_no FROM titles WHERE parent_id=? ORDER BY season_no,episode_no',[$id])->fetchAll()as$ep){
            $tasks[]=['action'=>'enrich','id'=>(int)$ep['id'],'label'=>'اطلاعات فصل '.$ep['season_no'].' قسمت '.$ep['episode_no']];
            foreach($this->catalog->db->run('SELECT provider_id FROM sources WHERE title_id=? AND traffic=1',[$ep['id']])->fetchAll()as$s)$tasks[]=['action'=>'links','kind'=>'episode','provider_id'=>$s['provider_id'],'label'=>'لینک فصل '.$ep['season_no'].' قسمت '.$ep['episode_no']];
        }
        return ['id'=>$id,'tasks'=>$tasks];
    }
    public function page(string $kind,int $page,int $traffic): array { return $this->logged('page:'.$kind.':'.$page.':'.$traffic,function()use($kind,$page,$traffic){
        $data=$this->upera->listing($kind,$page,$traffic);$key=$kind==='movie'?'movies':'series';
        if(!array_key_exists($key,$data)||!is_array($data[$key])) throw new \RuntimeException('فهرست Upera ساختار مورد انتظار را ندارد.');
        $ids=[];$errors=[];
        foreach($data[$key] as $r) {try{$r['type']=$kind;$localId=$this->catalog->upsert($r,$data['cdn']??[]);$ids[]=$localId;$this->queue('enrich',(string)$localId);$this->queue('detail',$kind.':'.$r['id']);if($kind==='movie'&&(int)($r['traffic']??0)===1)$this->queue('links','movie:'.$r['id']);}catch(\Throwable $e){$errors[]=['provider_id'=>$r['id']??null,'error'=>$e->getMessage()];}}
        return ['imported'=>count($ids),'ids'=>$ids,'errors'=>$errors,'page'=>$data['current_page']??$page,'last_page'=>$data['last_page']??$page];
    }); }
    public function details(string $kind,string $providerId): array { return $this->logged('detail:'.$providerId,function()use($kind,$providerId){
        $d=$this->upera->details($kind,$providerId);$r=$d[$kind]??null;
        if(!is_array($r)) throw new \RuntimeException('جزئیات Upera معتبر نیست.');
        $r['type']=$kind; $id=$this->catalog->upsert($r,$d['cdn']??[]); $episodes=[];
        if($kind==='series') foreach($d['season']??[] as $season=>$rows) foreach($rows as $ep){$ep['type']='episode';$ep['season_number']??=$season;$ep['owner']??=$r['owner']??'';$epId=$this->catalog->upsert($ep,$d['cdn']??[],$id);$episodes[]=$epId;$this->queue('enrich',(string)$epId);if((int)($ep['traffic']??0)===1)$this->queue('links','episode:'.$ep['id']);}
        return ['id'=>$id,'episodes'=>count($episodes)];
    }); }
    public function enrich(int $id): array {
        $row=$this->catalog->getRow($id);
        if ($row['kind']==='episode' && !$row['imdb_id']) {
            $parent=$this->catalog->getRow((int)$row['parent_id']);
            if(!$parent['imdb_id']) throw new \RuntimeException('ابتدا اطلاعات OMDb سریال را دریافت کنید.');
            $q=['i'=>$parent['imdb_id'],'Season'=>$row['season_no'],'Episode'=>$row['episode_no']];
        } else $q=$row['imdb_id']?['i'=>$row['imdb_id']]:['t'=>$row['title'],'type'=>$row['kind'],'y'=>substr($row['year'],0,4)];
        $data=$this->omdb->lookup($q);$canonical=$this->catalog->attachOmdb($id,$data);return ['id'=>$canonical,'fields'=>count($data['fields'])];
    }
    public function changes(int $hours,int $traffic): array { return $this->logged('changes:'.$traffic,function()use($hours,$traffic){
        $d=$this->upera->changes($hours,$traffic);if(!array_key_exists('new_titles',$d))throw new \RuntimeException('ساختار به‌روزرسانی تغییر کرده است.');
        $ids=[];$errors=[];
        foreach(Upera::records($d,'new_titles') as $r){try{
            if(($r['type']??'')==='episode'){
                $sid=$r['series_id']??null;$s=$sid?$this->catalog->db->run('SELECT title_id FROM sources WHERE provider_id=?',[$sid])->fetch():false;
                if(!$s)throw new \RuntimeException('سریال والد باید ابتدا وارد شود.');
                $changedId=$this->catalog->upsert($r,$d['cdn']??[],(int)$s['title_id']);$ids[]=$changedId;$this->queue('enrich',(string)$changedId,true);if((int)($r['traffic']??0)===1)$this->queue('links','episode:'.$r['id'],true);
            }else {$changedId=$this->catalog->upsert($r,$d['cdn']??[]);$ids[]=$changedId;$kind=$r['type']??'movie';$this->queue('enrich',(string)$changedId,true);$this->queue('detail',$kind.':'.$r['id'],true);if($kind==='movie'&&(int)($r['traffic']??0)===1)$this->queue('links','movie:'.$r['id'],true);}
        }catch(\Throwable $e){$errors[]=['provider_id'=>$r['id']??null,'error'=>$e->getMessage()];}}
        return ['updated'=>count($ids),'errors'=>$errors];
    }); }
    public function queue(string $action,string $target,bool $refresh=false): void {
        $db=$this->catalog->db;$key=$action.':'.$target;
        if($refresh)$db->run("UPDATE jobs SET status='pending',attempts=0,message='',updated_at=? WHERE job_key=? AND status<>'running'",[gmdate(DATE_ATOM),$key]);
        if(!$db->run('SELECT id FROM jobs WHERE job_key=?',[$key])->fetch())$db->run('INSERT INTO jobs(job_key,action,target,status,attempts,message,updated_at) VALUES(?,?,?, ?,0,?,?)',[$key,$action,$target,'pending','',gmdate(DATE_ATOM)]);
    }
    public function work(int $limit=5): array {
        $db=$this->catalog->db;$processed=[];
        // Recover jobs interrupted by a killed cPanel cron process. Only CLI runs this worker.
        $db->run("UPDATE jobs SET status='pending' WHERE status='running' AND updated_at<?",[gmdate(DATE_ATOM,time()-600)]);
        $eligible="status='pending' AND attempts<3";if(!$db->setting('omdb_key',config()['omdb_key']))$eligible.=" AND action<>'enrich'";if(!$db->setting('upera_ref',config()['upera_ref']))$eligible.=" AND action<>'links'";
        $jobs=$db->run("SELECT * FROM jobs WHERE ".$eligible." ORDER BY CASE action WHEN 'detail' THEN 0 WHEN 'enrich' THEN 1 ELSE 2 END,id LIMIT ".max(1,min(20,$limit)))->fetchAll();
        foreach($jobs as $job){
            if($job['action']==='enrich'&&!$db->setting('omdb_key',config()['omdb_key']))continue;
            if($job['action']==='links'&&!$db->setting('upera_ref',config()['upera_ref']))continue;
            $db->run("UPDATE jobs SET status='running',attempts=attempts+1,updated_at=? WHERE id=?",[gmdate(DATE_ATOM),$job['id']]);
            try{
                if($job['action']==='enrich')$out=$this->enrich((int)$job['target']);
                else {[$kind,$provider]=explode(':',$job['target'],2);$out=$job['action']==='detail'?$this->details($kind,$provider):$this->links($kind,$provider);}
                $db->run("UPDATE jobs SET status='done',message=?,updated_at=? WHERE id=?",[json($out),gmdate(DATE_ATOM),$job['id']]);$processed[]=['id'=>$job['id'],'status'=>'done'];
            }catch(\Throwable $e){$db->run("UPDATE jobs SET status=?,message=?,updated_at=? WHERE id=?",[(int)$job['attempts']>=2?'failed':'pending',$e->getMessage(),gmdate(DATE_ATOM),$job['id']]);$processed[]=['id'=>$job['id'],'error'=>$e->getMessage()];}
        }
        return ['jobs'=>$processed];
    }
    public function links(string $kind,string $providerId): array { return $this->logged('links:'.$providerId,function()use($kind,$providerId){
        $s=$this->catalog->db->run('SELECT * FROM sources WHERE provider_id=?',[$providerId])->fetch();
        if(!$s || (int)$s['traffic']!==1)throw new \RuntimeException('فقط محتوای ترافیکیِ واردشده قابل دریافت لینک رایگان است.');
        $row=$this->catalog->getRow((int)$s['title_id']);if($row['kind']!==$kind || !in_array($kind,['movie','episode'],true))throw new \InvalidArgumentException('نوع منبع معتبر نیست.');
        $data=$this->upera->affiliate($kind,$providerId);$found=[];$unclassified=0;
        // Inspect URL-bearing provider objects; do not manufacture URLs from a file code.
        $walk=function(array $node)use(&$walk,&$found,&$unclassified,$providerId,$s){
            $code=null;foreach(['code','name','filename','id']as$k){if(is_string($node[$k]??null)){try{MediaParser::parse($node[$k]);$code=$node[$k];break;}catch(\InvalidArgumentException){}}}
            $stream=null;$download=null;
            foreach($node as $key=>$v){
                if(is_array($v)){$walk($v);continue;}
                if(!is_string($v)||!secureUrl($v))continue;
                if(!in_array((string)$key,['stream','stream_url','play','play_link','play_url','download','download_url','download_link','link','url'],true))continue;
                try{$parsed=MediaParser::parse($v);$urlCode=$v;}catch(\InvalidArgumentException){$urlCode=$code;}
                if(!$urlCode){$unclassified++;continue;}
                if($code){$a=MediaParser::parse($code);$b=MediaParser::parse($urlCode);if($a!==$b){$unclassified++;continue;}}
                $code=$urlCode;
                if(in_array((string)$key,['stream','stream_url','play','play_link','play_url'],true))$stream=$v;else $download=$v;
            }
            if($code && ($stream||$download))$found[]=$this->catalog->media((int)$s['title_id'],['code'=>$code,'source_id'=>$providerId,'stream_url'=>$stream,'download_url'=>$download,'size_label'=>$node['size']??'','access_mode'=>'free']);
        };$walk($data);
        if(!$found)throw new \RuntimeException('هیچ لینک قابل تشخیص دریافت نشد؛ پاسخ حساب Upera باید بررسی شود.');
        return ['saved'=>count($found),'unclassified'=>$unclassified];
    }); }
    public function importFromUpera(string $providerId, ?string $kind = null, bool $publish = true, ?int $existingTitleId = null): array {
        $providerId = trim($providerId);
        $kinds = $kind ? [$kind] : ['movie', 'series'];
        $details = null;
        $foundKind = null;
        foreach ($kinds as $k) {
            try {
                $d = $this->upera->details($k, $providerId);
                if (!empty($d[$k]) && is_array($d[$k])) {
                    $details = $d;
                    $foundKind = $k;
                    break;
                }
            } catch (\Throwable) {}
        }
        if (!$details || !$foundKind) {
            throw new \RuntimeException('عنوان با شناسه Upera در سرور یافت نشد: ' . $providerId);
        }
        $r = $details[$foundKind];
        $r['type'] = $foundKind;
        $id = $existingTitleId ?: $this->catalog->upsert($r, $details['cdn'] ?? []);
        
        $sourceValues = [$id, (string)($r['owner'] ?? ''), (int)($r['traffic'] ?? 1), json($r)];
        $existingSource = $this->catalog->db->run('SELECT id FROM sources WHERE provider_id=?', [$providerId])->fetch();
        if ($existingSource) {
            $this->catalog->db->run('UPDATE sources SET title_id=?,owner=?,traffic=?,payload=? WHERE provider_id=?', [...$sourceValues, $providerId]);
        } else {
            $this->catalog->db->run('INSERT INTO sources(title_id,owner,traffic,payload,provider_id) VALUES(?,?,?,?,?)', [...$sourceValues, $providerId]);
        }

        try {
            $cart = $this->upera->qualities($foundKind, $providerId);
            $downloads = $cart['downloads'] ?? [];
            if (is_array($downloads)) {
                $isSub = !empty($r['subbed']) || empty($r['dubbed']);
                $langCode = $isSub ? '11' : '0';
                foreach ($downloads as $dl) {
                    $fileId = $dl['id'] ?? null;
                    $rawQuality = (string)($dl['quality'] ?? '');
                    $q = strtoupper(str_replace('P', '', $rawQuality));
                    if (str_contains($q, 'HQ_1080')) $q = 'HQ_1080';
                    elseif (str_contains($q, 'BLURAY')) $q = 'BLURAY';
                    elseif (!in_array($q, ['480', '720', '1080', 'HQ_1080', 'BLURAY'], true)) {
                        if (str_contains($q, '1080')) $q = '1080';
                        elseif (str_contains($q, '720')) $q = '720';
                        elseif (str_contains($q, '480')) $q = '480';
                        else $q = '720';
                    }
                    if ($fileId) {
                        $code = $fileId . '-' . $langCode . '-' . $q;
                        $url = 'https://filmcase.upera.tv/' . $code . '.mp4';
                        $size = (string)($dl['size'] ?? '');
                        try {
                            $this->catalog->media($id, [
                                'code' => $code,
                                'source_id' => $providerId,
                                'stream_url' => $url,
                                'download_url' => $url,
                                'size_label' => $size,
                                'access_mode' => 'free',
                            ]);
                        } catch (\Throwable) {}
                    }
                }
            }
        } catch (\Throwable) {}

        if ($foundKind === 'series' && !empty($details['season']) && is_array($details['season'])) {
            foreach ($details['season'] as $season => $rows) {
                if (is_array($rows)) {
                    foreach ($rows as $ep) {
                        $ep['type'] = 'episode';
                        $ep['season_number'] = $season;
                        $ep['owner'] = $r['owner'] ?? '';
                        $epId = $this->catalog->upsert($ep, $details['cdn'] ?? [], $id);
                        $epProviderId = (string)($ep['id'] ?? $ep['t_id'] ?? '');
                        if ($epProviderId !== '') {
                            try {
                                $epCart = $this->upera->qualities('episode', $epProviderId);
                                $epDownloads = $epCart['downloads'] ?? [];
                                if (is_array($epDownloads)) {
                                    $isSub = !empty($ep['subbed']) || !empty($r['subbed']) || empty($ep['dubbed']);
                                    $langCode = $isSub ? '11' : '0';
                                    foreach ($epDownloads as $dl) {
                                        $fileId = $dl['id'] ?? null;
                                        $rawQuality = (string)($dl['quality'] ?? '');
                                        $q = strtoupper(str_replace('P', '', $rawQuality));
                                        if (str_contains($q, 'HQ_1080')) $q = 'HQ_1080';
                                        elseif (str_contains($q, 'BLURAY')) $q = 'BLURAY';
                                        elseif (!in_array($q, ['480', '720', '1080', 'HQ_1080', 'BLURAY'], true)) {
                                            if (str_contains($q, '1080')) $q = '1080';
                                            elseif (str_contains($q, '720')) $q = '720';
                                            elseif (str_contains($q, '480')) $q = '480';
                                            else $q = '720';
                                        }
                                        if ($fileId) {
                                            $code = $fileId . '-' . $langCode . '-' . $q;
                                            $url = 'https://filmcase.upera.tv/' . $code . '.mp4';
                                            $size = (string)($dl['size'] ?? '');
                                            try {
                                                $this->catalog->media($epId, [
                                                    'code' => $code,
                                                    'source_id' => $epProviderId,
                                                    'stream_url' => $url,
                                                    'download_url' => $url,
                                                    'size_label' => $size,
                                                    'access_mode' => 'free',
                                                ]);
                                            } catch (\Throwable) {}
                                        }
                                    }
                                }
                            } catch (\Throwable) {}
                        }
                    }
                }
            }
        }

        $omdbKey = $this->catalog->db->setting('omdb_key', config()['omdb_key']);
        if ($omdbKey && !empty($r['name'])) {
            try {
                $q = ['t' => $r['name'], 'type' => $foundKind];
                if (!empty($r['year'])) $q['y'] = substr((string)$r['year'], 0, 4);
                $omdbData = $this->omdb->lookup($q);
                $this->catalog->attachOmdb($id, $omdbData);
            } catch (\Throwable) {}
        }

        if ($omdbKey && $foundKind === 'series') {
            $parentImdb = $this->catalog->db->run('SELECT imdb_id FROM titles WHERE id=?', [$id])->fetchColumn();
            if ($parentImdb) {
                $episodes = $this->catalog->db->run('SELECT id FROM titles WHERE parent_id=?', [$id])->fetchAll();
                foreach ($episodes as $ep) {
                    try {
                        $this->enrich((int)$ep['id']);
                    } catch (\Throwable) {}
                }
            }
        }

        if ($publish) {
            $nowIso = gmdate(DATE_ATOM);
            $this->catalog->db->run('UPDATE titles SET published=1, updated_at=? WHERE id=? OR parent_id=?', [$nowIso, $id, $id]);
        }

        return [
            'ok' => true,
            'id' => $id,
            'title' => $this->catalog->detail($id, true),
        ];
    }
    public function autoImport(string $input, bool $publish = true): array {
        $input = trim($input);
        if (preg_match('/([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})/i', $input, $m)) {
            return $this->importFromUpera($m[1], null, $publish);
        }
        if (preg_match('/(tt\d{7,10})/', $input, $m)) {
            $imdb = $m[1];
            $resolved = $this->resolveImdb($imdb);
        } elseif ($input !== '') {
            $data = $this->omdb->lookup(['t' => $input]);
            $id = $this->catalog->fromOmdb($data);
            $resolved = ['id' => $id, 'title' => $this->catalog->detail($id, true)];
        } else {
            throw new \InvalidArgumentException('شناسه IMDb یا عنوان اثر را وارد کنید.');
        }

        $id = (int)$resolved['id'];
        $warnings = [];

        foreach ([1, 0] as $traffic) {
            try {
                $discovered = $this->discoverImdb($id, $traffic);
                foreach ($discovered['warnings'] ?? [] as $w) {
                    if (!empty($w['message'])) $warnings[] = $w['message'];
                }
            } catch (\Throwable $e) {
                $warnings[] = $e->getMessage();
            }
        }

        $plan = $this->importPlan($id);
        foreach ($plan['tasks'] as $t) {
            if ($t['action'] === 'detail') {
                try {
                    $this->details($t['kind'], $t['provider_id']);
                } catch (\Throwable $e) {
                    $warnings[] = $e->getMessage();
                }
            }
        }

        $plan = $this->importPlan($id);
        $uperaRef = $this->catalog->db->setting('upera_ref', config()['upera_ref']);
        $uperaToken = $this->catalog->db->setting('upera_token', config()['upera_token']);
        $omdbKey = $this->catalog->db->setting('omdb_key', config()['omdb_key']);

        foreach ($plan['tasks'] as $t) {
            if ($t['action'] === 'enrich' && $omdbKey) {
                try {
                    $this->enrich((int)$t['id']);
                } catch (\Throwable $e) {
                    $warnings[] = $e->getMessage();
                }
            } elseif ($t['action'] === 'links' && ($uperaRef || $uperaToken)) {
                try {
                    $this->links($t['kind'], $t['provider_id']);
                } catch (\Throwable $e) {
                    $warnings[] = $e->getMessage();
                }
            }
        }

        if ($publish) {
            $nowIso = gmdate(DATE_ATOM);
            $this->catalog->db->run('UPDATE titles SET published=1, updated_at=? WHERE id=? OR parent_id=?', [$nowIso, $id, $id]);
        }

        $detail = $this->catalog->detail($id, true);
        $mediaCount = (int)$this->catalog->db->run('SELECT COUNT(*) FROM media WHERE title_id=? OR title_id IN (SELECT id FROM titles WHERE parent_id=?)', [$id, $id])->fetchColumn();
        $episodesCount = count($detail['episodes'] ?? []);

        return [
            'ok' => true,
            'id' => $id,
            'title' => $detail,
            'stats' => [
                'kind' => $detail['kind'],
                'episodes_count' => $episodesCount,
                'media_count' => $mediaCount,
                'published' => (bool)($detail['published'] ?? false),
                'warnings' => array_values(array_unique($warnings))
            ]
        ];
    }
}
