// Starts run.exe with the game's address range already set aside, so that nothing else can sit there.
#include <windows.h>
#include <stdio.h>
#include <string.h>
int main(){
	char*c=strchr(GetCommandLineA(),' '); char line[4000]; wsprintfA(line,"run.exe%s",c?c:"");
	for(int k=0;k<200;k++){
		STARTUPINFOA s={sizeof s}; PROCESS_INFORMATION p;
		if(!CreateProcessA("run.exe",line,0,0,TRUE,CREATE_SUSPENDED,0,0,&s,&p)){ printf("no start %d\n",(int)GetLastError()); return 9; }
		if(VirtualAllocEx(p.hProcess,(void*)0x400000,0x600000,MEM_RESERVE|MEM_COMMIT,PAGE_EXECUTE_READWRITE)){
			ResumeThread(p.hThread); WaitForSingleObject(p.hProcess,10000); DWORD r=99; GetExitCodeProcess(p.hProcess,&r); return r; }
		TerminateProcess(p.hProcess,0);
	}
	printf("place taken\n"); return 8;
}
