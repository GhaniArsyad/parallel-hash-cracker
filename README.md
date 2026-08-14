# Parallel Hash Cracker — Serial, OpenMP, dan CUDA

Proyek ini merupakan implementasi dan eksperimen parallel computing untuk menguji perbedaan performa antara eksekusi serial (CPU), OpenMP (CPU multi-thread), dan CUDA (GPU) dalam melakukan pencarian terhadap password numerik 6 digit menggunakan algoritma SHA-256.

Proyek digunakan untuk membandingkan:

waktu eksekusi;
throughput;
speedup;
efficiency;
pengaruh jumlah thread OpenMP;
pengaruh jumlah threads per block CUDA;
karakteristik CPU vs GPU dalam workload SHA-256.

Catatan: Program ini dibuat untuk eksperimen dan pembelajaran parallel computing. Pengujian dilakukan terhadap keyspace numerik 6 digit (000000–999999).


## Cara build
Build Project
Menggunakan CMake
Buat direktori build:
mkdir build
Masuk ke direktori:
cd build
Konfigurasi project:
cmake .. -G "Visual Studio 17 2022"
Jika CUDA terdeteksi, output konfigurasi akan menunjukkan compiler CUDA, misalnya:
-- The CXX compiler identification is MSVC
-- The CUDA compiler identification is NVIDIA
-- Found OpenMP
-- Configuring done
-- Generating done
Kemudian build:
cmake --build . --config Release

