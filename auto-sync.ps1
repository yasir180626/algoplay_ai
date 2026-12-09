
# ==========================================
# ALGOPLAY AI AUTO COMMIT & AUTO PUSH AGENT
# Stable Commit + Retry Push + Copilot Fallback
# ==========================================

$ErrorActionPreference = "Stop"

Set-Location $PSScriptRoot

$QuietSeconds = 20
$PollSeconds = 3
$RetryPushSeconds = 15
$AllowedBranch = "auto-sync-test"

function Invoke-Git {
    param([string[]]$GitArgs)

    $result = & git @GitArgs 2>&1

    if ($LASTEXITCODE -ne 0) {
        throw "Git gagal: $($result -join "`n")"
    }

    return $result
}

function Get-RepoStatus {
    $result = & git status --porcelain --untracked-files=all

    if ($LASTEXITCODE -ne 0) {
        throw "Tidak dapat membaca status Git."
    }

    return ($result -join "`n")
}

function Test-SecretFiles {
    param([string[]]$Files)

    $blocked = @(
        $Files | Where-Object {
            $_ -match '(?i)(^|/)\.env($|\.)' -or
            $_ -match '(?i)(^|/)gemini\.env\.json$' -or
            $_ -match '(?i)\.(pem|p12|pfx|key)$' -or
            $_ -match '(?i)(credentials|secrets?).*\.(json|ya?ml)$'
        }
    )

    if ($blocked.Count -gt 0) {
        throw "File rahasia terdeteksi: $($blocked -join ', ')"
    }
}

function Test-SecretContent {
    param([string[]]$Diff)

    $patterns = @(
        'AIza[0-9A-Za-z_-]{30,}',
        'gh[pousr]_[A-Za-z0-9_]{30,}',
        'github_pat_[A-Za-z0-9_]{30,}',
        'AKIA[0-9A-Z]{16}',
        '-----BEGIN .*PRIVATE KEY-----',
        '(?i)(api[_-]?key|client_secret|access[_-]?token|password)\s*[:=]\s*["''][^"'']{12,}["'']'
    )

    foreach ($line in $Diff) {
        if ($line -match '^\+\+\+') {
            continue
        }

        foreach ($pattern in $patterns) {
            if ($line -match $pattern) {
                throw "Pola yang berpotensi rahasia terdeteksi. Commit dihentikan."
            }
        }
    }
}

function Get-CommitMessage {
    param(
        [string]$Stat,
        [string]$Patch
    )

    $prompt = @"
Buat satu pesan Git commit untuk proyek Flutter AlgoPlay.

Aturan:
- Bahasa Inggris.
- Format Conventional Commits.
- Maksimal 72 karakter.
- Satu baris.
- Jangan gunakan Markdown atau tanda kutip.
- Jangan mengarang perubahan.

Ringkasan:
$Stat

Diff:
$Patch

Keluarkan hanya pesan commit.
"@

    Write-Host "[AGENT] Meminta Copilot..." -ForegroundColor Cyan

    $output = & copilot -p $prompt -s --no-ask-user 2>&1
    $exitCode = $LASTEXITCODE

    $message = ""

    if ($exitCode -eq 0) {
        $message = (($output | Out-String).Trim() -split "\r?\n")[0]
        $message = $message.Trim().Trim('"').Trim("'").Trim()
    }

    if (
        [string]::IsNullOrWhiteSpace($message) -or
        $message.Length -gt 100 -or
        $message -match '^(COPILOT_READY|```|Error)'
    ) {
        $message = "chore: update AlgoPlay project"
        Write-Host "[AGENT] Menggunakan pesan commit cadangan." -ForegroundColor Yellow
    }

    return $message
}

function Invoke-PushRetry {
    while ($true) {
        try {
            Write-Host "[AGENT] Mengirim commit ke GitHub..." -ForegroundColor Cyan

            Invoke-Git -GitArgs @(
                "push", "-u", "origin", "HEAD"
            ) | Out-Null

            Write-Host "[AGENT] Push berhasil!" -ForegroundColor Green
            return
        }
        catch {
            Write-Host "[AGENT] Push gagal: $($_.Exception.Message)" -ForegroundColor Red
            Write-Host "[AGENT] Commit tetap tersimpan lokal." -ForegroundColor Yellow
            Write-Host "[AGENT] Mencoba kembali dalam $RetryPushSeconds detik..." -ForegroundColor Yellow

            Start-Sleep -Seconds $RetryPushSeconds
        }
    }
}

function Invoke-AutoCommit {

    Write-Host "`n[AGENT] Memeriksa perubahan..." -ForegroundColor Cyan

    # Stage perubahan
    Invoke-Git -GitArgs @("add", "-A") | Out-Null

    $files = @(
        Invoke-Git -GitArgs @("diff", "--cached", "--name-only")
    )

    if ($files.Count -eq 0) {
        Write-Host "[AGENT] Tidak ada perubahan untuk commit."
        return
    }

    # Perlindungan file rahasia
    Test-SecretFiles -Files $files

    # Ambil diff
    $diff = @(
        Invoke-Git -GitArgs @(
            "diff", "--cached", "--no-ext-diff", "--unified=0"
        )
    )

    # Pemeriksaan secret
    $addedLines = @(
        $diff | Where-Object {
            $_ -match '^\+[^+]'
        }
    )

    Test-SecretContent -Diff $addedLines

    # Pemeriksaan whitespace
    Invoke-Git -GitArgs @("diff", "--cached", "--check") | Out-Null

    $stat = Invoke-Git -GitArgs @("diff", "--cached", "--stat")
    $patch = $diff -join "`n"

    if ($patch.Length -gt 12000) {
        $patch = $patch.Substring(0, 12000) +
            "`n[Diff dipotong]"
    }

    # Buat pesan commit
    $message = Get-CommitMessage `
        -Stat ($stat -join "`n") `
        -Patch $patch

    Write-Host "[AGENT] Pesan: $message" -ForegroundColor Green

    # Commit lokal
    Invoke-Git -GitArgs @(
        "commit", "-m", $message
    ) | Out-Null

    Write-Host "[AGENT] Commit berhasil tersimpan!" -ForegroundColor Green

    # Push terpisah dari commit
    Invoke-PushRetry
}

# Pastikan branch benar
$branch = (
    Invoke-Git -GitArgs @("branch", "--show-current") |
    Out-String
).Trim()

if ($branch -ne $AllowedBranch) {
    throw "Agent hanya boleh berjalan pada branch $AllowedBranch. Branch sekarang: $branch"
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "       ALGOPLAY AUTO COMMIT AGENT         " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Branch       : $branch"
Write-Host "Quiet Time   : $QuietSeconds detik"
Write-Host "Polling      : $PollSeconds detik"
Write-Host "Push Retry   : $RetryPushSeconds detik"
Write-Host "=========================================="
Write-Host "Tekan CTRL+C untuk menghentikan agent."

$lastStatus = Get-RepoStatus
$lastChange = Get-Date

if ($lastStatus.Trim()) {
    Write-Host "[AGENT] Perubahan awal ditemukan." -ForegroundColor Yellow
}
else {
    Write-Host "[AGENT] Menunggu perubahan file..." -ForegroundColor Cyan
}

while ($true) {

    Start-Sleep -Seconds $PollSeconds

    try {
        $currentStatus = Get-RepoStatus

        if ($currentStatus -ne $lastStatus) {
            $lastStatus = $currentStatus
            $lastChange = Get-Date

            Write-Host "[AGENT] Perubahan terdeteksi: $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor Yellow
            continue
        }

        if (
            $currentStatus.Trim() -and
            ((Get-Date) - $lastChange).TotalSeconds -ge $QuietSeconds
        ) {
            try {
                Invoke-AutoCommit
            }
            catch {
                Write-Host "[AGENT] COMMIT DITAHAN: $($_.Exception.Message)" -ForegroundColor Red
                Write-Host "[AGENT] Perubahan tetap dipertahankan." -ForegroundColor Yellow
            }

            $lastStatus = Get-RepoStatus
            $lastChange = Get-Date
        }
    }
    catch {
        Write-Host "[AGENT] ERROR: $($_.Exception.Message)" -ForegroundColor Red
        Start-Sleep -Seconds 5
    }
}
