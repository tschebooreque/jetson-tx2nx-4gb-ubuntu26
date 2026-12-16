// Same static binary on both boards: memory bandwidth, integer and float work, 1 thread and N threads.
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <pthread.h>
#include <time.h>
#include <sched.h>
#include <unistd.h>
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#define MB (1<<20)
static size_t N=64*MB/8;  // 64 MiB per array
static double bw_copy(void){double*a=malloc(N*8),*b=malloc(N*8);memset(a,1,N*8);memset(b,0,N*8);
 double best=1e9;for(int r=0;r<10;r++){double t=now();memcpy(b,a,N*8);t=now()-t;if(t<best)best=t;}
 volatile double s=b[N/2];(void)s;free(a);free(b);return 2.0*N*8/best/1e9;}
static double bw_triad(void){double*a=malloc(N*8),*b=malloc(N*8),*c=malloc(N*8);
 for(size_t i=0;i<N;i++){b[i]=i;c[i]=2*i;a[i]=0;}
 double best=1e9;for(int r=0;r<10;r++){double t=now();for(size_t i=0;i<N;i++)a[i]=b[i]+3.0*c[i];t=now()-t;if(t<best)best=t;}
 volatile double s=a[N/3];(void)s;free(a);free(b);free(c);return 3.0*N*8/best/1e9;}
typedef struct{int kind;long iters;double out;}job;
static void*work(void*p){job*j=p;
 if(j->kind==0){uint64_t x=88172645463325252ULL,h=0;for(long i=0;i<j->iters;i++){x^=x<<13;x^=x>>7;x^=x<<17;h=(h*31)^(x&0xffff);}j->out=(double)(h&1);}
 else{double x=0.5,y=0.25,z=0;for(long i=0;i<j->iters;i++){z+=x*y-z*0.000001;x=x*1.0000001+0.0000001;y=y*0.9999999+0.0000002;}j->out=z;}
 return 0;}
static double run(int kind,int th,long iters){pthread_t t[16];job j[16];double s=now();
 for(int i=0;i<th;i++){j[i].kind=kind;j[i].iters=iters;pthread_create(&t[i],0,work,&j[i]);}
 for(int i=0;i<th;i++)pthread_join(t[i],0);double d=now()-s;return th*(double)iters/d/1e6;}
int main(void){int nc=sysconf(_SC_NPROCESSORS_ONLN);
 printf("cpus %d\n",nc);
 printf("mem_copy_GBps %.2f\n",bw_copy());
 printf("mem_triad_GBps %.2f\n",bw_triad());
 printf("int_1t_Mops %.1f\n",run(0,1,400000000));
 printf("int_all_Mops %.1f\n",run(0,nc,400000000));
 printf("fp_1t_Mops %.1f\n",run(1,1,200000000));
 printf("fp_all_Mops %.1f\n",run(1,nc,200000000));
 return 0;}
