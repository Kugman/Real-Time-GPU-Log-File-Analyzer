#include <iostream>
#include <fstream>
#include <string>
#include <vector>
#include <thread>
#include <chrono>
#include <cuda_runtime.h>
#include <string.h>

using namespace std;


__global__
void count_pattern(const char* logData, int dataSize,
    const char* pattern, int patternSize, int* count) {

    int idx = blockIdx.x * blockDim.x + threadIdx.x;
    if (idx + patternSize > dataSize) return;

    bool match = true;
    for (int j = 0; j < patternSize; j++) {
        if (logData[idx + j] != pattern[j]) {
            match = false;
            break;
        }
    }
    if (match) {
        atomicAdd(count, 1);
    }
}

void analyzeLogGPU(const std::string& logData, const std::string& pattern) {
    char* d_log;
    char* d_pattern;
    int* d_count;
    int count = 0;

    cudaMalloc(&d_log, logData.size());
    cudaMalloc(&d_pattern, pattern.size());
    cudaMalloc(&d_count, sizeof(int));

    cudaMemcpy(d_log, logData.c_str(), logData.size(), cudaMemcpyHostToDevice);
    cudaMemcpy(d_pattern, pattern.c_str(), pattern.size(), cudaMemcpyHostToDevice);
    cudaMemcpy(d_count, &count, sizeof(int), cudaMemcpyHostToDevice);

    int threads = 256;
    int blocks = (logData.size() + threads - 1) / threads;
    count_pattern <<<blocks, threads >>> (d_log, logData.size(),
        d_pattern, pattern.size(), d_count);

    cudaMemcpy(&count, d_count, sizeof(int), cudaMemcpyDeviceToHost);

    cudaFree(d_log);
    cudaFree(d_pattern);
    cudaFree(d_count);

    std::cout << "Pattern \"" << pattern << "\" found " << count << " times\n";
}


int main() {

	string logFile = "test.log";

    ifstream file(logFile);
	while (true) {
		if (!file.is_open()) {
			cerr << "could not open log file" << endl;
			return 1;
		}
	}

	string content((istreambuf_iterator<char>(file)), istreambuf_iterator<char>());

	cout << "Analyzing...." << endl;
	   
    analyzeLogGPU(content, "ERROR");
    analyzeLogGPU(content, "WARNING");


	return 0;
}