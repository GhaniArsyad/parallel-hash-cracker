#include <chrono>
#include <iomanip>
#include <iostream>
#include <string>

#include "sha256.h"

// ============================================================
// Generate 6-digit candidate
//
// 0      -> 000000
// 1      -> 000001
// 123456 -> 123456
// 999999 -> 999999
// ============================================================

std::string generateCandidate(long long number)
{
    std::string candidate(6, '0');

    for (int i = 5; i >= 0; --i)
    {
        candidate[i] =
            static_cast<char>('0' + (number % 10));

        number /= 10;
    }

    return candidate;
}

int main()
{
    // ========================================================
    // Ethical benchmark
    // Hash dibuat sendiri dari password uji "123456"
    // ========================================================

    const std::string targetPassword = "123456";

    const std::string targetHash =
        sha256(targetPassword);

    // Full keyspace
    const long long totalCandidates = 1'000'000;

    std::cout << "========================================\n";
    std::cout << "       SERIAL SHA-256 BENCHMARK\n";
    std::cout << "========================================\n\n";

    std::cout << "Target password : "
              << targetPassword << "\n";

    std::cout << "Target hash     : "
              << targetHash << "\n";

    std::cout << "Keyspace        : "
              << totalCandidates << "\n\n";

    std::cout << "Starting benchmark...\n\n";

    long long totalChecked = 0;

    bool found = false;

    std::string foundPassword;

    long long foundIndex = -1;

    // ========================================================
    // START TIMER
    // ========================================================

    auto start =
        std::chrono::high_resolution_clock::now();

    // ========================================================
    // SERIAL FULL KEYSPACE
    //
    // IMPORTANT:
    // Kita TIDAK menggunakan break.
    //
    // Semua 1.000.000 kandidat harus diproses agar
    // workload sama dengan OpenMP dan CUDA.
    // ========================================================

    for (long long i = 0;
         i < totalCandidates;
         ++i)
    {
        std::string candidate =
            generateCandidate(i);

        std::string hash =
            sha256(candidate);

        ++totalChecked;

        if (hash == targetHash)
        {
            found = true;
            foundPassword = candidate;
            foundIndex = i;

            // Tidak menggunakan break.
            // Tetap lanjut sampai seluruh keyspace selesai.
        }
    }

    // ========================================================
    // STOP TIMER
    // ========================================================

    auto end =
        std::chrono::high_resolution_clock::now();

    std::chrono::duration<double> elapsed =
        end - start;

    double seconds =
        elapsed.count();

    double throughput =
        static_cast<double>(totalChecked)
        / seconds;

    // ========================================================
    // RESULT
    // ========================================================

    std::cout << "========================================\n";
    std::cout << "               RESULT\n";
    std::cout << "========================================\n";

    std::cout << "Candidates checked : "
              << totalChecked << "\n";

    std::cout << "Found              : "
              << (found ? "YES" : "NO")
              << "\n";

    if (found)
    {
        std::cout << "Password           : "
                  << foundPassword << "\n";

        std::cout << "Candidate index    : "
                  << foundIndex << "\n";
    }

    std::cout << std::fixed
              << std::setprecision(6);

    std::cout << "Time               : "
              << seconds
              << " seconds\n";

    std::cout << "Throughput         : "
              << throughput
              << " candidates/sec\n";

    std::cout << "========================================\n";

    return 0;
}