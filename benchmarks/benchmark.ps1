param(
    [string]$BuildDir = ".\build\Release",
    [int]$Candidates = 1000000,
    [string]$OutputCsv = ".\benchmark.csv"
)

$ErrorActionPreference = "Stop"

$openmpExe = Join-Path $BuildDir "openmp_hash.exe"
$cudaExe   = Join-Path $BuildDir "cuda_hash.exe"
$serialExe = Join-Path $BuildDir "serial_hash.exe"

if (-not (Test-Path $openmpExe)) { throw "Tidak ditemukan: $openmpExe" }g
if (-not (Test-Path $cudaExe))   { throw "Tidak ditemukan: $cudaExe" }

function Parse-Result {
    param([string]$Text, [string]$Implementation, [int]$Threads)

    $checked=0; $time=0.0; $throughput=0.0; $found="NO"; $password=""; $index=-1

    if ($Text -match 'Candidates checked\s*:\s*([0-9]+)') { $checked=[int64]$Matches[1] }
    if ($Text -match 'Found\s*:\s*(YES|NO)') { $found=$Matches[1] }
    if ($Text -match 'Password\s*:\s*(\S+)') { $password=$Matches[1] }
    if ($Text -match 'Candidate index\s*:\s*([0-9]+)') { $index=[int64]$Matches[1] }
    if ($Text -match 'Time\s*:\s*([0-9.]+)\s*seconds') { $time=[double]$Matches[1] }
    elseif ($Text -match 'GPU Time\s*:\s*([0-9.]+)\s*seconds') { $time=[double]$Matches[1] }
    if ($Text -match 'Throughput\s*:\s*([0-9.]+)\s*candidates/sec') { $throughput=[double]$Matches[1] }

    [pscustomobject]@{
        Timestamp=$((Get-Date).ToString("yyyy-MM-dd HH:mm:ss"))
        Implementation=$Implementation
        ThreadsOrBlock=$Threads
        Candidates=$checked
        Found=$found
        Password=$password
        CandidateIndex=$index
        TimeSeconds=$time
        ThroughputCandidatesPerSec=$throughput
    }
}

$results=@()

# OpenMP: 1-6 threads sesuai CPU Intel Core i5-9400F (6 core / 6 logical).
foreach ($threads in 1..6) {
    Write-Host "OpenMP: $threads thread(s)"
    $env:OMP_NUM_THREADS="$threads"
    $output=& $openmpExe $Candidates 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) {
        $results += Parse-Result $output "OpenMP" $threads
    } else {
        Write-Warning "OpenMP gagal pada $threads thread."
    }
}

# CUDA: threads/block dibaca dari output executable.
Write-Host "CUDA"
$output=& $cudaExe 2>&1 | Out-String
if ($LASTEXITCODE -eq 0) {
    $block=0
    if ($output -match 'Threads/block\s*:\s*([0-9]+)') { $block=[int]$Matches[1] }
    $results += Parse-Result $output "CUDA" $block
} else {
    Write-Warning "CUDA gagal dijalankan."
}

# Serial bersifat opsional.
if (Test-Path $serialExe) {
    Write-Host "Serial"
    $output=& $serialExe $Candidates 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) {
        $results += Parse-Result $output "Serial" 1
    }
}

if ($results.Count -eq 0) { throw "Tidak ada hasil benchmark." }

$results | Export-Csv -Path $OutputCsv -NoTypeInformation -Encoding UTF8
$results | Format-Table -AutoSize
Write-Host "`nHasil tersimpan: $OutputCsv" -ForegroundColor Green