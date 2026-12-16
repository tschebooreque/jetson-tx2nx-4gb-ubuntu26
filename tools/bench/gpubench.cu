// Compiled on each board with its own nvcc (sm_62). H2D/D2H/D2D bandwidth and FMA throughput.
#include <cstdio>
#include <cuda_runtime.h>
__global__ void fma_k(float*o,int n){float a=threadIdx.x*1e-3f,b=1.0001f,c=0.9999f;
 for(int i=0;i<n;i++){a=a*b+c;b=b*c+a*1e-7f;c=c*a*1e-7f+b;a=a*b+c;}o[blockIdx.x*blockDim.x+threadIdx.x]=a+b+c;}
__global__ void copy_k(const float4*a,float4*b,size_t n){size_t i=blockIdx.x*(size_t)blockDim.x+threadIdx.x;if(i<n)b[i]=a[i];}
int main(){cudaDeviceProp p;cudaGetDeviceProperties(&p,0);printf("gpu %s sm_%d%d clock_MHz %d\n",p.name,p.major,p.minor,p.clockRate/1000);
 size_t bytes=256u<<20;float*h;cudaMallocHost(&h,bytes);float*d1,*d2;cudaMalloc(&d1,bytes);cudaMalloc(&d2,bytes);
 cudaEvent_t s,e;cudaEventCreate(&s);cudaEventCreate(&e);float ms,best;
 best=1e9;for(int r=0;r<5;r++){cudaEventRecord(s);cudaMemcpy(d1,h,bytes,cudaMemcpyHostToDevice);cudaEventRecord(e);cudaEventSynchronize(e);cudaEventElapsedTime(&ms,s,e);if(ms<best)best=ms;}
 printf("h2d_GBps %.2f\n",bytes/best/1e6);
 best=1e9;for(int r=0;r<5;r++){cudaEventRecord(s);cudaMemcpy(h,d1,bytes,cudaMemcpyDeviceToHost);cudaEventRecord(e);cudaEventSynchronize(e);cudaEventElapsedTime(&ms,s,e);if(ms<best)best=ms;}
 printf("d2h_GBps %.2f\n",bytes/best/1e6);
 size_t n4=bytes/16;best=1e9;for(int r=0;r<5;r++){cudaEventRecord(s);copy_k<<<(n4+255)/256,256>>>((float4*)d1,(float4*)d2,n4);cudaEventRecord(e);cudaEventSynchronize(e);cudaEventElapsedTime(&ms,s,e);if(ms<best)best=ms;}
 printf("d2d_kernel_GBps %.2f\n",2.0*bytes/best/1e6);
 int blocks=p.multiProcessorCount*16,thr=256,it=20000;float*o;cudaMalloc(&o,blocks*thr*4);
 fma_k<<<blocks,thr>>>(o,100);cudaDeviceSynchronize();
 best=1e9;for(int r=0;r<3;r++){cudaEventRecord(s);fma_k<<<blocks,thr>>>(o,it);cudaEventRecord(e);cudaEventSynchronize(e);cudaEventElapsedTime(&ms,s,e);if(ms<best)best=ms;}
 printf("fma_GFLOPS %.1f\n",(double)blocks*thr*it*4*2/best/1e6);
 printf("err %s\n",cudaGetErrorString(cudaGetLastError()));return 0;}
