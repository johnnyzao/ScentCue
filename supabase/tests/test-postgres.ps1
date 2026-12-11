$ErrorActionPreference = 'Stop'
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$container = "scent-cue-sql-" + [guid]::NewGuid().ToString("N")
$root = Split-Path -Parent $PSScriptRoot
$started = $false

function Invoke-ScentPostgresFile([string] $File) {
    Get-Content -Raw -Encoding utf8 -LiteralPath $File |
        docker exec --interactive $container psql -X -U postgres -qAt -v ON_ERROR_STOP=1 -f -
    if ($LASTEXITCODE -ne 0) { throw "Falhou $File" }
}

try {
    docker run --detach --rm --name $container --network none --env POSTGRES_HOST_AUTH_METHOD=trust postgres:17-alpine | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Falhou o arranque do PostgreSQL isolado.' }
    $started = $true
    for ($index = 0; $index -lt 30; $index++) {
        # The entrypoint starts a temporary Unix-socket instance during bootstrap.
        docker exec $container pg_isready -h 127.0.0.1 -U postgres | Out-Null
        if ($LASTEXITCODE -eq 0) { break }
        Start-Sleep -Seconds 1
    }
    Invoke-ScentPostgresFile (Join-Path $PSScriptRoot 'bootstrap.sql')
    foreach ($migration in Get-ChildItem (Join-Path $root 'migrations') -Filter '*.sql' | Sort-Object Name) {
        Invoke-ScentPostgresFile $migration.FullName
    }
    Invoke-ScentPostgresFile (Join-Path $PSScriptRoot 'contracts.sql')
} finally {
    if ($started) { docker stop $container | Out-Null }
}
