#include <iostream>
#include <cuda_runtime.h>

__global__ void test_kernel(int* result)
{
    int tid = blockIdx.x * blockDim.x + threadIdx.x;

    result[tid] = 100 + tid;
}

int main()
{
    std::cout << "=== CUDA TEST ===" << std::endl;

    int deviceCount = 0;

    cudaError_t error = cudaGetDeviceCount(&deviceCount);

    if (error != cudaSuccess)
    {
        std::cout << "cudaGetDeviceCount failed: "
                  << cudaGetErrorString(error)
                  << std::endl;

        return 1;
    }

    std::cout << "GPU count: "
              << deviceCount
              << std::endl;

    if (deviceCount == 0)
    {
        std::cout << "No CUDA GPU detected!"
                  << std::endl;

        return 1;
    }

    cudaDeviceProp prop;

    cudaGetDeviceProperties(&prop, 0);

    std::cout << "GPU: "
              << prop.name
              << std::endl;

    std::cout << "Compute Capability: "
              << prop.major
              << "."
              << prop.minor
              << std::endl;

    const int N = 4;

    int h_result[N] = {-1, -1, -1, -1};

    int* d_result = nullptr;

    error = cudaMalloc(
        (void**)&d_result,
        N * sizeof(int)
    );

    if (error != cudaSuccess)
    {
        std::cout << "cudaMalloc failed: "
                  << cudaGetErrorString(error)
                  << std::endl;

        return 1;
    }

    std::cout << "Launching kernel..."
              << std::endl;

    test_kernel<<<1, N>>>(d_result);

    error = cudaGetLastError();

    if (error != cudaSuccess)
    {
        std::cout << "Kernel launch failed: "
                  << cudaGetErrorString(error)
                  << std::endl;

        cudaFree(d_result);
        return 1;
    }

    error = cudaDeviceSynchronize();

    if (error != cudaSuccess)
    {
        std::cout << "Kernel execution failed: "
                  << cudaGetErrorString(error)
                  << std::endl;

        cudaFree(d_result);
        return 1;
    }

    std::cout << "Kernel finished."
              << std::endl;

    error = cudaMemcpy(
        h_result,
        d_result,
        N * sizeof(int),
        cudaMemcpyDeviceToHost
    );

    if (error != cudaSuccess)
    {
        std::cout << "cudaMemcpy failed: "
                  << cudaGetErrorString(error)
                  << std::endl;

        cudaFree(d_result);
        return 1;
    }

    std::cout << std::endl;
    std::cout << "Results from GPU:" << std::endl;

    for (int i = 0; i < N; i++)
    {
        std::cout << "Thread "
                  << i
                  << " -> "
                  << h_result[i]
                  << std::endl;
    }

    cudaFree(d_result);

    return 0;
}