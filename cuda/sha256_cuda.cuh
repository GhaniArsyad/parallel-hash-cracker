#ifndef SHA256_CUDA_CUH
#define SHA256_CUDA_CUH

#include <cuda_runtime.h>

#define SHA256_DIGEST_SIZE 32

// Target SHA-256 disimpan di constant memory GPU
extern __constant__ unsigned char TARGET_HASH[SHA256_DIGEST_SIZE];

extern __constant__ unsigned int SHA256_K[64];

// CUDA brute-force kernel
__global__
void bruteForceKernel(
    unsigned char* result,
    unsigned long long* foundIndex,
    int* found);

#endif