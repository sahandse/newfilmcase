<?php
declare(strict_types=1);
require dirname(__DIR__).'/app/bootstrap.php';
use Filmcase\{Database,CinemaFeed};
function check(bool $ok,string $label): void {if(!$ok)throw new RuntimeException($label);echo "PASS: $label\n";}
$db=new Database(['dsn'=>'sqlite::memory:']);$db->migrate();
$requests=[];
$feed=new CinemaFeed($db,null,static function(string $url)use(&$requests):string{
    $requests[]=$url;
    if(str_ends_with($url,'/weekend/'))return '<div id="table"><table><tr><th>Date</th></tr><tr><td><a href="/weekend/test/">Test weekend</a></td><td>$10</td><td>1</td></tr></table></div>';
    if(str_contains($url,'/weekend/test/'))return '<div id="table"><table><tr><th>Rank</th></tr><tr><td>1</td><td>1</td><td>Contract film</td><td>$10</td><td>0%</td><td></td><td>5</td><td></td><td>$20</td><td>2</td></tr><tr><td>2</td><td>2</td><td>Malformed row</td><td>$2</td><td></td><td></td><td></td><td></td></tr></table></div>';
    if(str_ends_with($url,'/calendar/'))return '<div id="table"><table><tr><td><span class="mojo-group-label-text">Contract date</span></td></tr><tr><td><h3>Contract film</h3><a href="https://pro.imdb.com/title/tt1234567/">IMDb</a></td><td>Distributor</td><td>Wide</td></tr></table></div>';
    if(str_ends_with($url,'/feed'))return '<rss><channel><item><title>خبر قرارداد تست</title><link>https://vigiato.net/test-article</link><pubDate>Tue, 01 Dec 2026 10:00:00 GMT</pubDate><description>متن آزمایش</description></item></channel></rss>';
    throw new RuntimeException('Unexpected fixture request');
});
$bo=$feed->boxOffice();check($bo['ok']&&count($bo['items'])===1,'parse complete box office rows and skip short rows');
$cal=$feed->calendar();check($cal['ok']&&count($cal['groups'])===1,'parse real response shape into calendar groups');
$news=$feed->news();check(count($news['items'])===1&&$news['items'][0]['title']==='خبر قرارداد تست','publish only source articles without static additions');
check($news['items'][0]['date']==='Tue, 01 Dec 2026 10:00:00 GMT','preserve original source publication date');
check($news['items'][0]['image']===null,'missing article image is not substituted with stock photography');
$before=count($requests);$feed->boxOffice();$feed->calendar();$feed->news();check(count($requests)===$before,'cached feed reads avoid upstream requests');
check($feed->news('iran')['items']===[],'empty category does not silently show unrelated articles');
$offline=new CinemaFeed($db,null,static fn(string $url):string=>throw new RuntimeException('Offline'));
check($offline->boxOffice(true)['items']===$bo['items'],'upstream outage preserves existing cached data');
$emptyDb=new Database(['dsn'=>'sqlite::memory:']);$emptyDb->migrate();
$empty=new CinemaFeed($emptyDb,null,static fn(string $url):string=>throw new RuntimeException('Offline'));
check($empty->boxOffice()['ok']===false&&$empty->calendar()['ok']===false,'outage with no cache reports failure');
check($empty->news()['items']===[]&&$empty->news()['ok']===false,'news outage never invents articles');
