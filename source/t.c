// The plugin against a pretend game: same tree, same numbers as read from the real one on 2026-12-30.
#include <windows.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <setjmp.h>
#define F(w,o) (*(float *)((w)+(o)))
#define U(w,o) (*(uint32_t *)((w)+(o)))
#define P(w,o) (*(uint8_t **)((w)+(o)))
static uint8_t *g, mem[5][0x400], *list[6], *W[6]; static int mode, locks, bad, shows, calls; static DWORD now; static jmp_buf end; static void (*story)(DWORD);
static void lockf(void *l) { locks++; if (l != g + 0xAAD44E0) bad++; }
static void unlockf(void *l) { locks--; if (l != g + 0xAAD44E0) bad++; }
static void sizef(uint8_t *w) { calls++; if (locks != 1) bad++; if (mode == 1 || mode == 2) return; if (mode == 3) *(volatile int *)8 = 1; U(w,0x148) |= 0x100; }
static void placef(uint8_t *w) { calls++; if (locks != 1) bad++; if (mode == 1 || mode == 2) return; U(w,0x148) |= 0xC00; }
static void showf(uint8_t *w, int v) { shows++; if (locks != 1 || w != W[3]) bad++; w[0x154] = v; if (v && mode != 2) U(w,0x148) |= 0xC00; }
static void lay(void) { // box in the screen, the stack in the box less the margins
  F(W[3],0x120) = U(W[3],0x60)==2 ? 1600 : 0; F(W[4],0x120) = F(W[3],0x120) + (U(W[4],0x60)==2 ? 0 : F(W[4],0x30));
  F(W[5],0x120) = U(W[5],0x60)==2 ? F(W[3],0x120) + 3520 - F(W[4],0x38) - F(W[5],0x98) : F(W[3],0x120) + F(W[4],0x30);
}
static void left(void) { U(W[3],0x60)=0; F(W[3],0xA8)=F(W[3],0x120)=0; U(W[4],0x60)=0; F(W[4],0x30)=64; F(W[4],0x38)=0; U(W[5],0x60)=0; lay(); }
static void right(void) { U(W[3],0x60)=2; F(W[3],0xA8)=F(W[3],0x120)=1600; U(W[4],0x60)=2; F(W[4],0x30)=0; F(W[4],0x38)=64; U(W[5],0x60)=2; lay(); }
static void tick(DWORD ms) {
  if (locks) { bad++; puts("   WAITED WITH THE LOCK"); }
  if (U(W[3],0x148)) { lay(); U(W[3],0x148)=U(W[4],0x148)=U(W[5],0x148)=0; }
  now += ms; story(ms); if (now > 60000) longjmp(end, 1);
}
static void jmp(uint32_t at, void *f) { uint8_t *p = g + at; *p++=0x48; *p++=0xB8; memcpy(p,&f,8); p+=8; *p++=0xFF; *p=0xE0; }
static void sig(uint32_t at, const char *h) { for (int i=0;i<16;i++) { unsigned v; sscanf(h+2*i,"%2x",&v); g[at+i]=v; } }
static void make(void) {
  uint32_t vt[6]={0x6310BD0,0x619F590,0x61A16D0,0x6312440,0x6310470,0x631AD00};
  W[0]=g+0x74F2870; for (int i=0;i<5;i++) W[i+1]=mem[i];
  for (int i=0;i<6;i++) { memset(W[i],0,0x200); P(W[i],0)=g+vt[i]; P(W[i],0x70)=i?W[i-1]:0; F(W[i],0x98)=i<3?5120:i<5?3520:386; F(W[i],0x9C)=2160; W[i][0x154]=1; if (i<5) { list[i]=W[i+1]; U(W[i],0x16C)=1; P(W[i],0x170)=(uint8_t *)&list[i]; } }
  U(W[3],0x134)=0x07D0E461; U(W[4],0x134)=0x817F94DE; U(W[5],0x134)=0xF26B8A3A; U(W[5],0x64)=2; U(W[3],0x64)=U(W[4],0x64)=2; F(W[4],0x3C)=34; right();
}
static int due(DWORD t, DWORD ms) { return now >= t && now - ms < t; }
static void s_none(DWORD ms) {}
static void s_twice(DWORD ms) { if (due(5000,ms)||due(30000,ms)) left(); }
static void s_always(DWORD ms) { if (now>2000) left(); }
static void s_gone(DWORD ms) { if (due(3000,ms)) { U(W[2],0x16C)=0; P(W[2],0x170)=0; } if (due(9000,ms)) { P(W[2],0x170)=(uint8_t *)&list[2]; U(W[2],0x16C)=1; left(); } }
static void s_other(DWORD ms) { if (due(3000,ms)) { left(); U(W[3],0x60)=3; } }
static void s_wild(DWORD ms) { if (due(3000,ms)) P(W[2],0x170)=(uint8_t *)0x1234; }
static void s_part(DWORD ms) { if (due(3000,ms)) { U(W[5],0x60)=0; lay(); printf("   (like the photo: right edge at %.0f)\n", F(W[5],0x120)+F(W[5],0x98)); } }
static int R(void) { return F(W[5],0x120)+386==5056 && U(W[5],0x60)==2 && U(W[3],0x60)==2 && F(W[3],0x120)==1600 && U(W[4],0x60)==2 && F(W[4],0x30)==0 && F(W[4],0x38)==64; }
int main(int c, char **v) {
  int n = atoi(v[1]); HMODULE h = LoadLibraryA("ViceHook.dll");
  g = VirtualAlloc(0, 0xAAE0000, MEM_RESERVE|MEM_COMMIT, PAGE_EXECUTE_READWRITE); if (!g) return 9;
  sig(0x4B40,"41574156565755534883ec288b691c48"); sig(0x4D9DAB0,"488b01ff4910752a49b800000000ffff"); sig(0x66A450,"564883ec204889ce488b4970ba000200"); sig(0x66A390,"564883ec204889ce488b4970ba000800");
  sig(0xB844A0,"564883ec2038915401000075064883c4"); memcpy(g+0xB844A0+16,"\x20\x5E\xC3\x48\x83\xC4\x20\x5E",8); jmp(0xB844A0+24,showf);
  if (n == 8) g[0x66A450] ^= 1;
  make();
  ((void (*)(void *, void *))GetProcAddress(h,"vh_set"))(g,tick);
  HMODULE m = LoadLibraryA("HintsRight.asi"); ((void (*)(void))GetProcAddress(m,"ViceHookOnLoad"))();
  int on = ((int (*)(void))GetProcAddress(h,"vh_has"))();
  if (n == 8) { printf("%s other game build: stays off\n", !on ? "PASS" : "FAIL"); return on; }
  jmp(0x4B40,lockf); jmp(0x4D9DAB0,unlockf); jmp(0x66A450,sizef); jmp(0x66A390,placef);
  static const char *N[]={"always right: nothing touched","goes left twice: both put back","needs hiding and showing: put back","nothing moves it: says so","the game's call faults: off, lock let go","game puts it left all the time: gives up","box gone, comes back left: put back","layout it doesn't know: left alone","","bad pointer in the tree: nothing touched","only the stack left, as test 1 left it: put back"};
  void (*S[])(DWORD)={s_none,s_twice,s_twice,s_twice,s_twice,s_always,s_gone,s_other,0,s_wild,s_part}; int M[]={0,0,1,2,3,0,0,0,0,0,0};
  story=S[n]; mode=M[n]; if (!setjmp(end)) ((void (*)(void))GetProcAddress(h,"vh_run"))();
  int ok = on && !bad && !locks && (n==0?R()&&!calls : n==1?R()&&calls==12&&!shows : n==2?R()&&shows==4 : n==3?F(W[3],0x120)==0&&shows==4&&U(W[5],0x60)==2 : n==4?calls==1 : n==5?calls==60 : n==6?R()&&calls==6 : n==7?U(W[3],0x60)==3&&!calls : n==10?R()&&calls==6 : !calls);
  printf("%s %s (calls %d, shows %d, bad %d)\n", ok?"PASS":"FAIL", N[n], calls, shows, bad); fflush(stdout); ExitProcess(!ok);
}
