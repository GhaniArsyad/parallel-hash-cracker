Write-Host "========================================"
Write-Host "Building Parallel Hash Cracker"
Write-Host "========================================"

cmake -S . -B build

if ($LASTEXITCODE -ne 0) {
    Write-Host "CMake configuration failed."
    exit 1
}

cmake --build build --config Release

if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed."
    exit 1
}

Write-Host ""
Write-Host "Build completed successfully."
Write-Host ""
Write-Host "Executables:"
Write-Host "  build/Release/serial_hash.exe"
Write-Host "  build/Release/openmp_hash.exe"
Write-Host "  build/Release/cuda_hash.exe"