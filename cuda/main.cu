#include <cuda_runtime.h>

#include <chrono>
#include <iomanip>
#include <iostream>
#include <string>

#include "sha256_cuda.cuh"

// ============================================================
// CUDA error checking
// ============================================================

#define CUDA_CHECK(call)                                      \
do                                                           \
{                                                            \
    cudaError_t error = (call);                              \
                                                             \
    if (error != cudaSuccess)                                \
    {                                                        \
        std::cerr << "CUDA ERROR: "                           \
                  << cudaGetErrorString(error)               \
                  << std::endl;                              \
        return 1;                                            \
    }                                                        \
} while (0)

// ============================================================
// Target SHA-256
// SHA-256("123456")
// ============================================================
// ============================================================
// Convert integer to 6-digit candidate
//
// 0      -> 000000
// 1      -> 000001
// 123456 -> 123456
// ============================================================

__device__
void generateCandidate(
    unsigned long long number,
    unsigned char* candidate)
{
    for (int i = 5; i >= 0; --i)
    {
        candidate[i] =
            static_cast<unsigned char>(
                '0' + (number % 10));

        number /= 10;
    }
}

// ============================================================
// Compare two SHA-256 hashes
// ============================================================

__device__
bool hashesEqual(
    const unsigned char* a,
    const unsigned char* b)
{
    for (int i = 0; i < 32; ++i)
    {
        if (a[i] != b[i])
        {
            return false;
        }
    }

    return true;
}

// ============================================================
// CUDA brute-force kernel
//
// Setiap CUDA thread menguji satu kandidat.
// ============================================================

__global__
void bruteForceKernel(
    unsigned char* result,
    unsigned long long* foundIndex,
    int* found)
{
    unsigned long long index =
        static_cast<unsigned long long>(
            blockIdx.x) * blockDim.x
            + threadIdx.x;

    // Keyspace = 1,000,000
    if (index >= 1000000ULL)
    {
        return;
    }
    // thread berikutnya tidak perlu melanjutkan.
    unsigned char candidate[6];

    generateCandidate(
        index,
        candidate);

    // --------------------------------------------------------
    // SHA-256 state
    // --------------------------------------------------------

    unsigned char input[64];

    for (int i = 0; i < 64; ++i)
    {
        input[i] = 0;
    }

    for (int i = 0; i < 6; ++i)
    {
        input[i] = candidate[i];
    }

    // Padding SHA-256
    input[6] = 0x80;

    // Panjang message = 6 bytes = 48 bits
    input[63] = 48;

    // --------------------------------------------------------
    // SHA-256 initial hash values
    // --------------------------------------------------------

    unsigned int H[8] =
    {
        0x6a09e667,
        0xbb67ae85,
        0x3c6ef372,
        0xa54ff53a,
        0x510e527f,
        0x9b05688c,
        0x1f83d9ab,
        0x5be0cd19
    };


    // --------------------------------------------------------
    // Prepare message schedule
    // --------------------------------------------------------

    unsigned int W[64];

    for (int i = 0; i < 16; ++i)
    {
        W[i] =
            (static_cast<unsigned int>(input[i * 4]) << 24)
            |
            (static_cast<unsigned int>(input[i * 4 + 1]) << 16)
            |
            (static_cast<unsigned int>(input[i * 4 + 2]) << 8)
            |
            (static_cast<unsigned int>(input[i * 4 + 3]));
    }

    for (int i = 16; i < 64; ++i)
    {
        unsigned int s0 =
            ((W[i - 15] >> 7) |
             (W[i - 15] << 25))
            ^
            ((W[i - 15] >> 18) |
             (W[i - 15] << 14))
            ^
            (W[i - 15] >> 3);

        unsigned int s1 =
            ((W[i - 2] >> 17) |
             (W[i - 2] << 15))
            ^
            ((W[i - 2] >> 19) |
             (W[i - 2] << 13))
            ^
            (W[i - 2] >> 10);

        W[i] =
            W[i - 16]
            + s0
            + W[i - 7]
            + s1;
    }

    // --------------------------------------------------------
    // Compression
    // --------------------------------------------------------

    unsigned int a = H[0];
    unsigned int b = H[1];
    unsigned int c = H[2];
    unsigned int d = H[3];

    unsigned int e = H[4];
    unsigned int f = H[5];
    unsigned int g = H[6];
    unsigned int h = H[7];

    for (int i = 0; i < 64; ++i)
    {
        unsigned int S1 =
            ((e >> 6) | (e << 26))
            ^
            ((e >> 11) | (e << 21))
            ^
            ((e >> 25) | (e << 7));

        unsigned int ch =
            (e & f) ^ (~e & g);

        unsigned int temp1 =
         h + S1 + ch + SHA256_K[i] + W[i];

        unsigned int S0 =
            ((a >> 2) | (a << 30))
            ^
            ((a >> 13) | (a << 19))
            ^
            ((a >> 22) | (a << 10));

        unsigned int maj =
            (a & b) ^ (a & c) ^ (b & c);

        unsigned int temp2 =
            S0 + maj;

        h = g;
        g = f;
        f = e;
        e = d + temp1;

        d = c;
        c = b;
        b = a;
        a = temp1 + temp2;
    }

    H[0] += a;
    H[1] += b;
    H[2] += c;
    H[3] += d;
    H[4] += e;
    H[5] += f;
    H[6] += g;
    H[7] += h;

    // --------------------------------------------------------
    // Convert digest to bytes
    // --------------------------------------------------------

    unsigned char digest[32];

    for (int i = 0; i < 8; ++i)
    {
        digest[i * 4] =
            (H[i] >> 24) & 0xff;

        digest[i * 4 + 1] =
            (H[i] >> 16) & 0xff;

        digest[i * 4 + 2] =
            (H[i] >> 8) & 0xff;

        digest[i * 4 + 3] =
            H[i] & 0xff;
    }

    // --------------------------------------------------------
    // Compare target
    // --------------------------------------------------------

    if (hashesEqual(
        digest,
        TARGET_HASH))
{
    atomicExch(found, 1);

    *foundIndex = index;

    for (int i = 0; i < 6; ++i)
    {
        result[i] = candidate[i];
    }
}
}

// ============================================================
// Main
// ============================================================

int main()
{
    std::cout
        << "========================================\n"
        << "       CUDA SHA-256 BRUTE FORCE\n"
        << "========================================\n\n";

    const unsigned long long totalCandidates =
        1'000'000ULL;
   
    // GPU information


    cudaDeviceProp prop{};

    CUDA_CHECK(
        cudaGetDeviceProperties(
            &prop,
            0));

    std::cout
        << "GPU      : "
        << prop.name
        << "\n";

    std::cout
        << "VRAM     : "
        << prop.totalGlobalMem / (1024 * 1024)
        << " MB\n";

    std::cout
        << "SM count : "
        << prop.multiProcessorCount
        << "\n\n";

    // --------------------------------------------------------
    // Device memory
    // --------------------------------------------------------

    unsigned char* d_result = nullptr;

    unsigned long long* d_foundIndex = nullptr;

    int* d_found = nullptr;

    CUDA_CHECK(
        cudaMalloc(
            &d_result,
            6));

    CUDA_CHECK(
        cudaMalloc(
            &d_foundIndex,
            sizeof(unsigned long long)));

    CUDA_CHECK(
        cudaMalloc(
            &d_found,
            sizeof(int)));

    // Initialize
    CUDA_CHECK(
        cudaMemset(
            d_result,
            0,
            6));

    CUDA_CHECK(
        cudaMemset(
            d_foundIndex,
            0,
            sizeof(unsigned long long)));

    CUDA_CHECK(
        cudaMemset(
            d_found,
            0,
            sizeof(int)));

    // --------------------------------------------------------
    // CUDA configuration
    // --------------------------------------------------------

    const int threadsPerBlock = 256;

    const int blocks =
        static_cast<int>(
            (totalCandidates +
             threadsPerBlock - 1)
            / threadsPerBlock);

    std::cout
        << "Candidates : "
        << totalCandidates
        << "\n";

    std::cout
        << "Threads/block : "
        << threadsPerBlock
        << "\n";

    std::cout
        << "Blocks        : "
        << blocks
        << "\n\n";

    // --------------------------------------------------------
    // CUDA timing
    // --------------------------------------------------------

    cudaEvent_t start;
    cudaEvent_t stop;

    CUDA_CHECK(
        cudaEventCreate(&start));

    CUDA_CHECK(
        cudaEventCreate(&stop));

    CUDA_CHECK(
        cudaEventRecord(start));

    // --------------------------------------------------------
    // Launch kernel
    // --------------------------------------------------------

    bruteForceKernel<<<
        blocks,
        threadsPerBlock
    >>>(
        d_result,
        d_foundIndex,
        d_found);

    CUDA_CHECK(
        cudaGetLastError());

    CUDA_CHECK(
        cudaEventRecord(stop));

    CUDA_CHECK(
        cudaEventSynchronize(stop));

    float milliseconds = 0.0f;

    CUDA_CHECK(
        cudaEventElapsedTime(
            &milliseconds,
            start,
            stop));

    // --------------------------------------------------------
    // Copy result
    // --------------------------------------------------------

    unsigned char h_result[6];

    unsigned long long h_foundIndex = 0;

    int h_found = 0;

    CUDA_CHECK(
        cudaMemcpy(
            h_result,
            d_result,
            6,
            cudaMemcpyDeviceToHost));

    CUDA_CHECK(
        cudaMemcpy(
            &h_foundIndex,
            d_foundIndex,
            sizeof(unsigned long long),
            cudaMemcpyDeviceToHost));

    CUDA_CHECK(
        cudaMemcpy(
            &h_found,
            d_found,
            sizeof(int),
            cudaMemcpyDeviceToHost));

    // --------------------------------------------------------
    // Result
    // --------------------------------------------------------

    double seconds =
        milliseconds / 1000.0;

    double throughput =
        static_cast<double>(totalCandidates)
        / seconds;

    std::cout
        << "\n========================================\n"
        << "               RESULT\n"
        << "========================================\n";

    std::cout
        << "Candidates checked : "
        << totalCandidates
        << "\n";

    std::cout
        << "Found              : "
        << (h_found ? "YES" : "NO")
        << "\n";

    if (h_found)
    {
        std::cout
            << "Password           : ";

        for (int i = 0; i < 6; ++i)
        {
            std::cout
                << static_cast<char>(
                    h_result[i]);
        }

        std::cout << "\n";

        std::cout
            << "Candidate index    : "
            << h_foundIndex
            << "\n";
    }

    std::cout
        << std::fixed
        << std::setprecision(6);

    std::cout
        << "GPU Time           : "
        << seconds
        << " seconds\n";

    std::cout
        << "Throughput         : "
        << throughput
        << " candidates/sec\n";

    std::cout
        << "Threads/block      : "
        << threadsPerBlock
        << "\n";

    std::cout
        << "========================================\n";

    // --------------------------------------------------------
    // Cleanup
    // --------------------------------------------------------

    cudaEventDestroy(start);
    cudaEventDestroy(stop);

    cudaFree(d_result);
    cudaFree(d_foundIndex);
    cudaFree(d_found);

    return 0;
}