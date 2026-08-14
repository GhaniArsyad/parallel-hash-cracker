#include <chrono>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <string>
#include <omp.h>

#include "../serial/sha256.h"

// ============================================================
// Generate 6-digit candidate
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

int main(int argc, char* argv[])
{
    long long totalCandidates = 1'000'000;

    int numThreads = omp_get_max_threads();

    // Argumen pertama = jumlah kandidat
    if (argc >= 2)
    {
        totalCandidates =
            std::atoll(argv[1]);
    }

    // Argumen kedua = jumlah thread
    if (argc >= 3)
    {
        numThreads =
            std::atoi(argv[2]);
    }

    // Tentukan jumlah thread OpenMP
    omp_set_num_threads(numThreads);

    const std::string targetPassword = "123456";

    const std::string targetHash =
        sha256(targetPassword);

    bool found = false;

    std::string foundPassword;

    long long foundIndex = -1;

    // Digunakan untuk memenuhi requirement
    // reduction pada OpenMP.
    long long totalChecked = 0;

    std::cout << "========================================\n";
    std::cout << "       OPENMP SHA-256 BRUTE FORCE\n";
    std::cout << "========================================\n\n";

    std::cout << "Target password : "
              << targetPassword << "\n";

    std::cout << "Target hash     : "
              << targetHash << "\n";

    std::cout << "Keyspace        : "
              << totalCandidates << "\n";

    std::cout << "OpenMP threads  : "
          << numThreads << "\n\n";

    auto start =
        std::chrono::high_resolution_clock::now();

    // ========================================================
    // OPENMP PARALLEL FOR
    //
    // reduction:
    // totalChecked dihitung oleh setiap thread kemudian
    // hasilnya digabungkan oleh OpenMP.
    // ========================================================

    #pragma omp parallel for reduction(+:totalChecked)
    for (long long i = 0;
         i < totalCandidates;
         ++i)
    {
        std::string candidate =
            generateCandidate(i);

        std::string hash =
            sha256(candidate);

        totalChecked++;

        if (hash == targetHash)
        {
            /*
             * Beberapa thread mungkin menemukan target
             * hampir bersamaan.
             *
             * Critical digunakan agar penulisan hasil
             * dilakukan secara aman.
             */

            #pragma omp critical
            {
                if (!found)
                {
                    found = true;
                    foundPassword = candidate;
                    foundIndex = i;
                }
            }
        }
    }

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

    std::cout << "\n========================================\n";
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

    std::cout << "Threads used       : "
          << numThreads
          << "\n";

    std::cout << "========================================\n";

    return 0;
}