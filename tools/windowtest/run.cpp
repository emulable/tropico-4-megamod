// Runs the game's own window code (three functions of Tropico4.exe) with every Windows call replaced by one that only writes down what it was asked.
#include <windows.h>
#include <stdio.h>
#include <string.h>
#include <setjmp.h>
static jmp_buf out;
typedef unsigned char u8; typedef unsigned int u32;
static int DW=3840, DH=2160, WL=0, WT=0, WR=3840, WB=2112;	// desktop, work area
static LONG rx,ry,rw,rh; static u32 style; static int calls;
static HWND FAKE=(HWND)0x1234;
static BOOL WINAPI f_spi(UINT a,UINT b,PVOID p,UINT c){ if(a==0x30){RECT*r=(RECT*)p;r->left=WL;r->top=WT;r->right=WR;r->bottom=WB;} return TRUE; }
static BOOL WINAPI f_adj(LPRECT r,DWORD s,BOOL m,DWORD e){ return AdjustWindowRectEx(r,s,m,e); }
static HWND WINAPI f_create(DWORD ex,LPCSTR c,LPCSTR n,DWORD s,int x,int y,int w,int h,HWND p,HMENU m,HINSTANCE i,LPVOID l){ style=s;rx=x;ry=y;rw=w;rh=h; printf("  CreateWindow style %08X at %d,%d size %dx%d\n",s,x,y,w,h); *(HWND*)0x845AF0=FAKE; RECT r={0,0,0,0}; AdjustWindowRectEx(&r,s,FALSE,0); *(int*)0x845AF8=w-(r.right-r.left); *(int*)0x845AFC=h-(r.bottom-r.top); *(int*)0x845B00=x-r.left; *(int*)0x845B04=y-r.top; longjmp(out,1); }
static LONG WINAPI f_setlong(HWND h,int i,LONG v){ if(i==-16){ style=v; printf("  SetWindowLong style %08X\n",v);} else printf("  SetWindowLong %d\n",i); return 0; }
static BOOL WINAPI f_pos(HWND h,HWND a,int x,int y,int w,int hh,UINT f){ rx=x;ry=y;rw=w;rh=hh; printf("  SetWindowPos at %d,%d size %dx%d after %d flags %X\n",x,y,w,hh,(int)a,f); return TRUE; }
static BOOL WINAPI f_info(HWND h,PWINDOWINFO p){ RECT r={0,0,0,0}; AdjustWindowRectEx(&r,style,FALSE,0); p->rcClient.left=rx-r.left;p->rcClient.top=ry-r.top;p->rcClient.right=rx+rw-r.right;p->rcClient.bottom=ry+rh-r.bottom; return TRUE; }
static ATOM WINAPI f_reg(const WNDCLASSEXA*c){ return 1; }
static HMODULE WINAPI f_mod(LPCSTR){ return (HMODULE)0x400000; }
static HGDIOBJ WINAPI f_h0(){ return 0; }
static BOOL WINAPI f_show(HWND,int){ return TRUE; }
static BOOL WINAPI f_one(HWND){ return TRUE; }
static HICON WINAPI f_icon(HINSTANCE,LPCSTR){ return 0; }
static HMENU WINAPI f_menu(HINSTANCE,LPCSTR){ return 0; }
static HWND WINAPI f_owner(int,LPCSTR,HMENU,HINSTANCE){ return 0; }
static void WINAPI f_other(){ printf("  another Windows call\n"); ExitProcess(3); }
static u8* img;
static void put(u32 iat,void*f){ *(void**)(UINT_PTR)iat=f; }
static LONG WINAPI crash(EXCEPTION_POINTERS*e){ printf("CRASH %08X at %08X\n",(u32)e->ExceptionRecord->ExceptionCode,(u32)e->ContextRecord->Eip); fflush(stdout); ExitProcess(2); }
static void show(const char*what){ printf("%s: flags %X, style kept %08X, client %d x %d at %d,%d, window style %08X\n",what,*(u32*)0x845AF4,*(u32*)0x845AEC,*(int*)0x845AF8,*(int*)0x845AFC,*(int*)0x845B00,*(int*)0x845B04,style); }
int main(int n,char**a){
	setvbuf(stdout,0,_IONBF,0);
	SetUnhandledExceptionFilter(crash);
	FILE*f=fopen(a[1],"rb"); static u8 d[8<<20]; size_t sz=fread(d,1,sizeof d,f); fclose(f);
	img=(u8*)0x400000; MEMORY_BASIC_INFORMATION mb; VirtualQuery(img,&mb,sizeof mb);
	if(mb.State!=MEM_COMMIT||mb.RegionSize<0x600000){ printf("place not set aside\n"); return 1; }
	IMAGE_NT_HEADERS32*h=(IMAGE_NT_HEADERS32*)(d+((IMAGE_DOS_HEADER*)d)->e_lfanew);
	IMAGE_SECTION_HEADER*s=IMAGE_FIRST_SECTION(h);
	for(int i=0;i<h->FileHeader.NumberOfSections;i++) memcpy(img+s[i].VirtualAddress,d+s[i].PointerToRawData,s[i].SizeOfRawData);
	for(u32 x=0x776000;x<0x776600;x+=4) if(*(u32*)x) put(x,f_other);
	put(0x776434,f_spi);put(0x7763B8,f_adj);put(0x7763FC,f_create);put(0x7763A0,f_setlong);put(0x776390,f_pos);put(0x7763C0,f_info);put(0x7763F4,f_reg);
	put(0x7762A4,f_mod);put(0x7763F0,f_icon);put(0x7763F8,f_menu);put(0x776400,f_show);put(0x776404,f_one);
	// the switch's value as the program's own start-up routine stores it (the immediate in the code)
	u32 var=0x8808DC; *(u32*)var=*(u32*)0x75E206;
	printf("switch at start %08X\n",*(u32*)var);
	for(int i=2;i<n;i++){
		char c; int w=0,hh=0,fl=0; u32 v=0;
		if(sscanf(a[i],"set=%x",&v)==1){ *(u32*)var=v; printf("script sets the switch to %08X\n",v); continue; }
		if(sscanf(a[i],"work=%d,%d,%d,%d",&WL,&WT,&WR,&WB)==4) continue;
		if(sscanf(a[i],"%c%dx%d,%d",&c,&w,&hh,&fl)<3) continue;
		u32 spb,spa;
		if(c=='c'){	// create: name, width, height, flags, icon
			u8(*fn)(const char*,int,int,int,int)=(u8(*)(const char*,int,int,int,int))0x42D0D0; int r;
			printf("create %dx%d flags %X\n",w,hh,fl); *(u32*)0x845AF0=0; (void)r;
			if(!setjmp(out)) fn("Tropico 4",w,hh,fl,0);
		}else{		// change: width, height, full screen
			void(*fn)(int,int,int)=(void(*)(int,int,int))0x429AB0; void(*place)()=(void(*)())0x429930;
			u8 was=*(u8*)0x845AF4&1;
			printf("change to %dx%d %s\n",w,hh,fl?"full screen":"window");
			__asm mov spb,esp
			fn(w,hh,fl); 
			if(!fl){ w=*(int*)0x845AF8; hh=*(int*)0x845AFC; }	// (as ApplyVideoModeChange does it, 004BD1F0)
			fn(w,hh,fl); if(was&&!fl) place();
			__asm mov spa,esp
			if(spb!=spa) printf("STACK WRONG\n");
		}
		show("  now");
	}
}
