// Dead Air: stereo float pipe to the Windows multimedia default playback device.
// Read only the parent game's mix. Closing stdin ends playback.
#include <windows.h>
#include <mmsystem.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#define N 512
#define Q 6
static WAVEHDR headers[Q];
static int16_t pcm[Q][2*N];
static int read_block(HANDLE in, float *buffer) {
    DWORD left=sizeof(float)*2*N, got=0;
    BYTE *cursor=(BYTE*)buffer;
    while(left) {
        if(!ReadFile(in,cursor,left,&got,NULL)||!got) return 0;
        cursor+=got;
        left-=got;
    }
    return 1;
}
int WINAPI WinMain(HINSTANCE inst,HINSTANCE prev,LPSTR args,int show) {
    (void)inst;(void)prev;(void)show;
    DWORD rate=(DWORD)strtoul(args,NULL,10);
    if(rate<8000 || rate>192000) return 10;
    HANDLE in=GetStdHandle(STD_INPUT_HANDLE);
    if(GetFileType(in)!=FILE_TYPE_PIPE) return 11;
    int test=strstr(args,"test-pipe")!=NULL;
    HWAVEOUT out=NULL;
    WAVEFORMATEX fmt={WAVE_FORMAT_PCM,2,rate,rate*4,4,16,0};
    HANDLE done=CreateEventW(NULL,FALSE,FALSE,NULL);
    if(!done) return 12;
    if(!test && waveOutOpen(&out,WAVE_MAPPER,&fmt,(DWORD_PTR)done,0,CALLBACK_EVENT)!=MMSYSERR_NOERROR) return 13;
    unsigned slot=0, blocks=0;
    float input[2*N];
    int audible=0, status=0;
    while(read_block(in,input)){
        WAVEHDR *h=&headers[slot];
        if(!test) {
            while(h->dwFlags&WHDR_INQUEUE) {
                if(WaitForSingleObject(done,1200)!=WAIT_OBJECT_0){status=14;goto end;}
            }
        }
        for(unsigned i=0;i<2*N;i++){
            float v=input[i];
            if(!(v>=-1.0f && v<=1.0f)) v=(v>1.f?1.f:v< -1.f?-1.f:0.f);
            pcm[slot][i]=(int16_t)(v*24575.f);
            if(pcm[slot][i]>128 || pcm[slot][i]<-128) audible=1;
        }
        if(!test) {
            if(!(h->dwFlags&WHDR_PREPARED)) {
                h->lpData=(LPSTR)pcm[slot];
                h->dwBufferLength=sizeof(pcm[slot]);
                if(waveOutPrepareHeader(out,h,sizeof(*h))!=MMSYSERR_NOERROR){status=15;break;}
            }
            if(waveOutWrite(out,h,sizeof(*h))!=MMSYSERR_NOERROR){status=16;break;}
        }
        slot=(slot+1)%Q;
        blocks++;
        if(test && blocks>=32) return audible?0:17;
    }
end:
    if(out) {
        waveOutReset(out);
        for(unsigned i=0;i<Q;i++)
            if(headers[i].dwFlags&WHDR_PREPARED) waveOutUnprepareHeader(out,&headers[i],sizeof(WAVEHDR));
        waveOutClose(out);
    }
    CloseHandle(done);
    return test?18:status;
}
