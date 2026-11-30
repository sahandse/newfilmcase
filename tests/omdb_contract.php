<?php
require dirname(__DIR__).'/app/bootstrap.php';
$db=new Filmcase\Database(['dsn'=>'sqlite::memory:']);$db->migrate();$catalog=new Filmcase\Catalog($db);
$id=$catalog->fromOmdb(Filmcase\Omdb::normalize(['imdbID'=>'tt1234567','Type'=>'movie','Title'=>'Contract title','Year'=>'2024','Director'=>'Director One','Actors'=>'Actor One','Writer'=>'Writer One','Awards'=>'1 win.','Language'=>'Persian','Released'=>'01 Jan 2024','imdbRating'=>'8.4','imdbVotes'=>'123,456','Ratings'=>[['Source'=>'Metacritic','Value'=>'80/100']]]));
$db->run('UPDATE titles SET published=1 WHERE id=?',[$id]);
foreach(['Director One','Actor One','Writer One'] as $name){
    if($catalog->list('',$name,1)['total']!==1)throw new RuntimeException('People search failed: '.$name);
}
$detail=$catalog->detail($id);
if($detail['omdb']['Awards']!=='1 win.'||$detail['omdb']['Ratings'][0]['Value']!=='80/100')throw new RuntimeException('OMDb fields not preserved');
echo "OMDb people search and stored metadata checks passed.\n";
