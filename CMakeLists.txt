cmake_minimum_required(VERSION 3.20)

project(ParallelHashCracker
    VERSION 1.0
    LANGUAGES CXX CUDA
)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# ============================================================
# OpenMP
# ============================================================

find_package(OpenMP REQUIRED)

# ============================================================
# SERIAL
# ============================================================

add_executable(serial_hash
    serial/main.cpp
    serial/sha256.cpp
)

target_include_directories(serial_hash
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/serial
)

if(MSVC)
    target_compile_options(serial_hash PRIVATE /W4)
else()
    target_compile_options(serial_hash PRIVATE -Wall -Wextra -O2)
endif()

# ============================================================
# OPENMP
# ============================================================

add_executable(openmp_hash
    openmp/main.cpp
    serial/sha256.cpp
)

target_include_directories(openmp_hash
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/serial
)

target_link_libraries(openmp_hash
    PRIVATE
    OpenMP::OpenMP_CXX
)

if(MSVC)
    target_compile_options(openmp_hash PRIVATE /W4)
else()
    target_compile_options(openmp_hash PRIVATE -Wall -Wextra -O2)
endif()

# ============================================================
# CUDA
# ============================================================

enable_language(CUDA)

set(CMAKE_CUDA_STANDARD 17)
set(CMAKE_CUDA_STANDARD_REQUIRED ON)

# NVIDIA GeForce GTX 1050 Ti
# Compute Capability = 6.1
set(CMAKE_CUDA_ARCHITECTURES 61)

add_executable(cuda_hash
    cuda/main.cu
    cuda/sha256_cuda.cu
)

target_include_directories(cuda_hash
    PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/cuda
)

set_target_properties(cuda_hash PROPERTIES
    CUDA_SEPARABLE_COMPILATION ON
)

# CUDA compiler options
target_compile_options(cuda_hash PRIVATE
    $<$<COMPILE_LANGUAGE:CUDA>:-Xcompiler=/W3>
)