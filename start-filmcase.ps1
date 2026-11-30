$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$php = (Get-Command php -ErrorAction Stop).Source
$baseUrl = 'http://localhost:8080'
try {
    $response = Invoke-WebRequest "$baseUrl/api.php?route=session" -TimeoutSec 2
    if ($response.Content -notmatch 'csrf') { throw 'Port 8080 is occupied by another application.' }
} catch {
    if ($_.Exception.Message -like '*occupied*') { throw }
    Start-Process -FilePath $php -ArgumentList @('-S', 'localhost:8080', '-t', 'public') -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot/storage/server.log" -RedirectStandardError "$PSScriptRoot/storage/server-error.log"
    $ready = $false
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 250
        try { $response = Invoke-WebRequest "$baseUrl/api.php?route=session" -TimeoutSec 2; if ($response.Content -match 'csrf') { $ready = $true; break } } catch { }
    }
    if (-not $ready) { throw 'Filmcase failed to start. See storage/server-error.log.' }
}
Start-Process "$baseUrl/#admin"
