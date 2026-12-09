
# ==========================================
# ALGOPLAY AI AUTO COMMIT & AUTO PUSH AGENT
# ==========================================

$ErrorActionPreference = "Stop"

Set-Location $PSScriptRoot

$QuietSeconds = 20
$PollSeconds = 3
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

function Invoke-AutoCommit {

    Write-Host "`n[AGENT] Memeriksa perubahan..." -ForegroundColor Cyan

    # Stage perubahan yang tidak diabaikan Git
    Invoke-Git -GitArgs @("add", "-A") | Out-Null

    $files = @(Invoke-Git -GitArgs @(
        "diff", "--cached", "--name-only"
    ))

    if ($files.Count -eq 0) {
        Write-Host "[AGENT] Tidak ada perubahan untuk di-commit."
        return
    }

    # Tolak nama file yang berpotensi mengandung rahasia
    $blockedFiles = @(
        $files | Where-Object {
            $_ -match '(?i)(^|/)\.env($|\.)' -or
            $_ -match '(?i)(^|/)gemini\.env\.json$' -or
            $_ -match '(?i)\.(pem|p12|pfx|key)$' -or
            $_ -match '(?i)(credentials|secrets?).*\.(json|ya?ml)$'
        }
    )

    if ($blockedFiles.Count -gt 0) {
        throw "File berpotensi rahasia ditemukan: $($blockedFiles -join ', '). Periksa staging secara manual."
    }

    # Periksa perubahan teks yang akan di-commit
    $diff = @(Invoke-Git -GitArgs @(
        "diff", "--cached", "--no-ext-diff", "--unified=0"
    ))

    $addedLines = @(
        $diff | Where-Object {
            $_ -match '^\+[^+]'
        }
    )

    $secretPatterns = @(
        'AIza[0-9A-Za-z_-]{30,}',
        'gh[pousr]_[A-Za-z0-9_]{30,}',
        'github_pat_[A-Za-z0-9_]{30,}',
        'AKIA[0-9A-Z]{16}',
        '-----BEGIN .*PRIVATE KEY-----',
        '(?i)(api[_-]?key|client_secret|access[_-]?token|password)\s*[:=]\s*["''][^"'']{12,}["'']'
    )

    foreach ($line in $addedLines) {
        foreach ($pattern in $secretPatterns) {
            if ($line -match $pattern) {
                throw "Pola yang berpotensi rahasia terdeteksi pada perubahan. Commit dibatalkan."
            }
        }
    }

    # Periksa whitespace dan konflik patch
    Invoke-Git -GitArgs @("diff", "--cached", "--check") | Out-Null

    # Siapkan konteks untuk Copilot
    $stat = Invoke-Git -GitArgs @("diff", "--cached", "--stat")
    $patch = $diff -join "`n"

    if ($patch.Length -gt 12000) {
        $patch = $patch.Substring(0, 12000) +
            "`n[Diff dipotong untuk membatasi ukuran prompt]"
    }

    $prompt = @"
Buat satu pesan Git commit untuk proyek Flutter AlgoPlay.

Aturan:
- Gunakan bahasa Inggris.
- Gunakan format Conventional Commits.
- Maksimal 72 karakter.
- Satu baris saja.
- Jangan gunakan Markdown atau tanda kutip.
- Jangan mengarang perubahan yang tidak terlihat.

Ringkasan perubahan:
$($stat -join "`n")

Diff:
$patch

Keluarkan hanya pesan commit.
"@

    Write-Host "[AGENT] Meminta Copilot membuat pesan commit..." -ForegroundColor Cyan

    $copilotOutput = & copilot -p $prompt -s --no-ask-user 2>&1
    $copilotExitCode = $LASTEXITCODE

    if ($copilotExitCode -ne 0) {
        throw "Copilot CLI gagal membuat pesan commit."
    }

    $message = (($copilotOutput | Out-String).Trim() -split "\r?\n")[0]
    $message = $message.Trim().Trim('"').Trim("'").Trim()

    if (
        [string]::IsNullOrWhiteSpace($message) -or
        $message.Length -gt 100 -or
        $message -match '^(COPILOT_READY|```|Error)'
    ) {
        throw "Pesan commit dari Copilot tidak valid: $message"
    }

    Write-Host "[AGENT] Pesan commit: $message" -ForegroundColor Green

    # Commit dan push ke branch pengujian
    Invoke-Git -GitArgs @("commit", "-m", $message) | Out-Null

    Write-Host "[AGENT] Commit berhasil. Mengirim ke GitHub..." -ForegroundColor Cyan

    Invoke-Git -GitArgs @("push", "-u", "origin", "HEAD") | Out-Null

    Write-Host "[AGENT] Commit dan push berhasil!" -ForegroundColor Green
}

# Pastikan branch pengujian aktif
$branch = (Invoke-Git -GitArgs @("branch", "--show-current") | Out-String).Trim()

if ($branch -ne $AllowedBranch) {
    throw "Agent hanya boleh berjalan pada branch $AllowedBranch. Branch sekarang: $branch"
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "       ALGOPLAY AUTO COMMIT AGENT         " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Branch        : $branch"
Write-Host "Waktu tunggu  : $QuietSeconds detik"
Write-Host "Polling       : $PollSeconds detik"
Write-Host "Tekan Ctrl+C untuk menghentikan agent."
Write-Host "=========================================="

$lastStatus = Get-RepoStatus
$lastChange = Get-Date

if ($lastStatus.Trim()) {
    Write-Host "[AGENT] Menemukan perubahan awal. Menunggu perubahan stabil..."
}
else {
    Write-Host "[AGENT] Menunggu perubahan file..."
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
                Write-Host "[AGENT] DIBATALKAN: $($_.Exception.Message)" -ForegroundColor Red
                Write-Host "[AGENT] Periksa perubahan secara manual sebelum melanjutkan." -ForegroundColor Yellow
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
