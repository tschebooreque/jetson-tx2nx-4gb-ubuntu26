// CPU stress, one thread pinned to each online CPU (ignores isolcpus). Prints work per CPU every 10 s.
// Usage: stress SECONDS. Same static binary on both boards.
#define _GNU_SOURCE
#include <pthread.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>
static volatile unsigned long cnt[64]; static volatile int stop;
static void *w(void *a){ long i=(long)a; cpu_set_t s; CPU_ZERO(&s); CPU_SET(i,&s); sched_setaffinity(0,sizeof s,&s);
  unsigned long x=88172645463325252UL+i; double f=1.0+i, g=1.0000001;
  while(!stop){ for(int k=0;k<100000;k++){ x^=x<<13; x^=x>>7; x^=x<<17; f=f*g+1e-9; if(f>2.0) f-=1.0; }
    cnt[i]+= 1 + (x&0) + (unsigned long)(f*0); } return 0; }
int main(int c,char**v){ int n=sysconf(_SC_NPROCESSORS_ONLN), dur=c>1?atoi(v[1]):60; pthread_t t[64]; unsigned long last[64]={0};
  for(long i=0;i<n;i++) pthread_create(&t[i],0,w,(void*)i);
  for(int s=0;s<dur;s+=10){ sleep(10); time_t now=time(0); struct tm *tm=localtime(&now); printf("%02d:%02d:%02d",tm->tm_hour,tm->tm_min,tm->tm_sec);
    unsigned long tot=0; for(int i=0;i<n;i++){ unsigned long d=cnt[i]-last[i]; last[i]=cnt[i]; tot+=d; printf(" c%d=%lu",i,d); } printf(" total=%lu\n",tot); fflush(stdout); }
  stop=1; for(int i=0;i<n;i++) pthread_join(t[i],0); return 0; }
