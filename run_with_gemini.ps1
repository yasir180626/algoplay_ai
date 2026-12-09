$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$configPath = Join-Path $projectRoot 'gemini.env.json'
$examplePath = Join-Path $projectRoot 'gemini.env.example.json'

if (-not (Test-Path $configPath)) {
    Copy-Item $examplePath $configPath
    throw 'gemini.env.json dibuat dari template. Isi GEMINI_API_KEY dengan kunci baru, lalu jalankan script ini lagi.'
}

try {
    $config = Get-Content $configPath -Raw | ConvertFrom-Json
} catch {
    throw 'gemini.env.json bukan JSON yang valid. Perbaiki formatnya sebelum menjalankan aplikasi.'
}

if ([string]::IsNullOrWhiteSpace($config.GEMINI_API_KEY) -or
    $config.GEMINI_API_KEY -eq 'YOUR_GEMINI_API_KEY') {
    throw 'GEMINI_API_KEY belum diisi di gemini.env.json.'
}

Push-Location $projectRoot
try {
    & flutter run --dart-define-from-file=gemini.env.json @args
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
