<?php
declare(strict_types=1);
function filmcase_asset_version(): string {
    $hash=hash_init('sha256');
    foreach(['app.js','ui.js','studio.js','app.css','vispar-pages.css','vispar-adapted.css','minimal.css'] as $file)hash_update_file($hash,__DIR__.'/assets/'.$file);
    return substr(hash_final($hash),0,16);
}

