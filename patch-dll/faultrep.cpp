// faultrep.dll for Tropico 4, part of the mod 4K UI Scaling.
//
// The changes patch-exe.ps1 writes into Tropico4.exe, made in memory instead: no file of the game is changed, and deleting
// this DLL takes them out. The game loads faultrep.dll (Windows' crash reporting) from its own folder and asks it for one
// function, ReportFault, which is passed on to Windows' own file. The name is one that picture and sound mods leave alone.
//
// Two builds are known, by their PE time stamps: GOG 1.06 (1433259298), patched as the DLL loads, and Steam (1369838862),
// whose code is scrambled in the file and is patched once it has unscrambled itself. In any other program, or if a single
// byte is not as expected, nothing is changed. What it did is written to exe-patch.log beside it. mod/t4gfx.lua reads
// "all changes made, lights 10000" there to know that the list of lights is long.
#include <windows.h>
#include <stdio.h>
#include <string.h>

struct Patch { const char *name; DWORD at; DWORD len; const BYTE *orig; const BYTE *repl; void *cave; };

// ---- new code. Each piece replaces a stretch of the game's code and jumps back behind it. --------------------------

// Letter buffer: the game's buffer for one letter is 64 x 64 at [esp+48h] with no size check. The stack frame is made
// 0x80BC bytes (from 0x103C) and the buffer 128 wide and 256 rows, filled from the top row down (stride -128), so the
// top row is at [esp+48h+0x8000-0x80] = [esp+7FC8h].
static DWORD back_raster = 0x68B117, back_copy = 0x68B192, back_window = 0x70FABB, back_names = 0x643F6E;

static __declspec(naked) void cave_raster()
{
    __asm {
        lea eax, [esp + 0x7FD4]         // 0x7FC8 and the 12 bytes pushed just before
        fst dword ptr [esp + 4]
        fstp dword ptr [esp]
        push esi
        push edi
        push eax
        mov eax, [ecx + 4]
        push eax
        mov eax, [esp + 0x2C]
        jmp dword ptr [back_raster]
    }
}

static __declspec(naked) void cave_copy()
{
    __asm {
        lea edx, [esp + edx + 0x7FC8]
        mov [esp + 0x14], esi
        jmp dword ptr [back_copy]
    }
}

// Window frame: full screen (bl odd) has no frame; a window takes its style from hr.ShowCollisionsRange.
static const DWORD *win_var = (const DWORD *)0x83CD4C;

static __declspec(naked) void cave_window()
{
    __asm {
        test bl, 1
        jnz full
        mov eax, dword ptr [win_var]
        mov eax, [eax]
        jmp dword ptr [back_window]
    full:
        mov eax, 0x80000000
        jmp dword ptr [back_window]
    }
}

// Shader values "VS" and "PS": with shaders above 2 GB allowed, D3DX takes no names in place of handles, so the handle
// is asked for first (GetParameterByName, vtable +24h; GetVertexShader +DCh; GetPixelShader +D8h).
static __declspec(naked) void cave_names()
{
    __asm {
        mov eax, [esi + 0x10]
        push edi
        mov dword ptr [ebx], 0
        mov ecx, [eax]
        push 0x7F3120                   // "VS"
        push 0
        push eax
        call dword ptr [ecx + 0x24]
        push eax
        mov eax, [esi + 0x10]
        mov ecx, [eax]
        push eax
        call dword ptr [ecx + 0xDC]
        mov eax, [esi + 0x10]
        push ebx
        mov ecx, [eax]
        push 0x7F3124                   // "PS"
        push 0
        push eax
        call dword ptr [ecx + 0x24]
        push eax
        mov eax, [esi + 0x10]
        mov ecx, [eax]
        push eax
        call dword ptr [ecx + 0xD8]
        cmp dword ptr [edi], 0
        jmp dword ptr [back_names]
    }
}

#include "patches_steam.h"
#include "patches_gog.h"

// ---- applying ------------------------------------------------------------------------------------------------------

static HMODULE self;
static volatile LONG done, busy;

static void log_line(const char *text, const char *more)
{
    char path[MAX_PATH];
    if (!GetModuleFileNameA(self, path, MAX_PATH)) return;
    char *slash = strrchr(path, '\\');
    if (!slash) return;
    strcpy_s(slash + 1, MAX_PATH - (slash + 1 - path), "exe-patch.log");
    static bool begun;
    HANDLE f = CreateFileA(path, FILE_APPEND_DATA, FILE_SHARE_READ, NULL, begun ? OPEN_ALWAYS : CREATE_ALWAYS, 0, NULL);
    begun = true;
    if (f == INVALID_HANDLE_VALUE) return;
    char line[300];
    DWORD n = (DWORD)_snprintf_s(line, sizeof line, _TRUNCATE, "%s%s\r\n", text, more), out;
    WriteFile(f, line, n, &out, NULL);
    CloseHandle(f);
}

static bool write_at(DWORD at, const BYTE *bytes, DWORD len)
{
    DWORD old, again;
    if (!VirtualProtect((void *)at, len, PAGE_EXECUTE_READWRITE, &old)) return false;
    memcpy((void *)at, bytes, len);
    VirtualProtect((void *)at, len, old, &again);
    FlushInstructionCache(GetCurrentProcess(), (void *)at, len);
    return true;
}

// The first change whose bytes are not as expected, or count if all are.
static int first_wrong(const Patch *list, int count, bool patched)
{
    int i;
    for (i = 0; i < count; i++) {
        const Patch &p = list[i];
        if (patched && !p.repl) continue;
        if (memcmp((void *)p.at, patched ? p.repl : p.orig, p.len) != 0) break;
    }
    return i;
}

static bool matches(const Patch *list, int count, bool patched)
{
    return first_wrong(list, count, patched) == count;
}

// All or nothing: true when every change is made.
static bool apply(const Patch *list, int count)
{
    for (int i = 0; i < count; i++) {
        const Patch &p = list[i];
        BYTE jump[64];
        const BYTE *bytes = p.repl;
        if (p.cave) {
            memset(jump, 0x90, p.len);
            jump[0] = 0xE9;
            *(DWORD *)(jump + 1) = (DWORD)p.cave - (p.at + 5);
            bytes = jump;
        }
        if (!write_at(p.at, bytes, p.len)) { log_line("could not write: ", p.name); return false; }
    }
    return true;
}

#define COUNT(a) (int)(sizeof a / sizeof a[0])

// Steam's code unscrambles itself within seconds of the start. If it is still not as expected this long after, it is
// another program than the one known, and the log says where it differs. (Also written if the game is closed sooner.)
#define PATIENCE 120000
static DWORD loaded;

static void give_up(void)
{
    int i = first_wrong(STEAM, COUNT(STEAM), false);
    if (i < COUNT(STEAM)) log_line("nothing changed: the program's code is not as expected, first at: ", STEAM[i].name);
    else log_line("nothing changed: the program ended before the changes could be made", "");
}

// Steam's: does nothing while the code is not (yet) what is expected, that is, still scrambled.
static void try_patch(const char *when)
{
    if (done || InterlockedExchange(&busy, 1)) return;
    if (matches(STEAM, COUNT(STEAM), false)) {
        if (apply(STEAM, COUNT(STEAM))) {
            // if the game has given the variable its first value already, give it ours
            if (*(DWORD *)0x83CD4C == 100) { DWORD frame = 0x10CE0000; write_at(0x83CD4C, (BYTE *)&frame, 4); }
            log_line("patched, all changes made, lights 10000, at ", when);
        }
        done = 1;
    } else if (GetTickCount() - loaded > PATIENCE) {
        give_up();
        done = 1;
    }
    InterlockedExchange(&busy, 0);
}

// GOG's: the code is plain in the file, so it is all done before the game's first instruction.
static void patch_gog(void)
{
    if (matches(GOG, COUNT(GOG), false)) { if (apply(GOG, COUNT(GOG))) log_line("patched, all changes made, lights 10000", ""); }
    else if (matches(GOG, COUNT(GOG), true)) log_line("Tropico4.exe is patched already (patch-exe.ps1): nothing to do", "");
    else log_line("Tropico4.exe is not as expected: nothing changed", "");
}

// ---- when: the first call the unscrambled program makes to Windows --------------------------------------------------

static void (WINAPI *real_time)(LPFILETIME);
static void (WINAPI *real_info)(LPSTARTUPINFOA);
static LPSTR (WINAPI *real_line)(void);

static void WINAPI my_time(LPFILETIME t) { try_patch("GetSystemTimeAsFileTime"); real_time(t); }
static void WINAPI my_info(LPSTARTUPINFOA s) { try_patch("GetStartupInfoA"); real_info(s); }
static LPSTR WINAPI my_line(void) { try_patch("GetCommandLineA"); return real_line(); }

// Puts our function into the game's table of imported functions.
static void hook(const char *name, void *mine, void **real)
{
    BYTE *base = (BYTE *)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    IMAGE_DATA_DIRECTORY dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    for (IMAGE_IMPORT_DESCRIPTOR *d = (IMAGE_IMPORT_DESCRIPTOR *)(base + dir.VirtualAddress); d->Name; d++) {
        if (_stricmp((char *)(base + d->Name), "KERNEL32.dll") != 0 || !d->OriginalFirstThunk) continue;
        IMAGE_THUNK_DATA *names = (IMAGE_THUNK_DATA *)(base + d->OriginalFirstThunk);
        IMAGE_THUNK_DATA *slots = (IMAGE_THUNK_DATA *)(base + d->FirstThunk);
        for (; names->u1.AddressOfData; names++, slots++) {
            if (IMAGE_SNAP_BY_ORDINAL(names->u1.Ordinal)) continue;
            IMAGE_IMPORT_BY_NAME *n = (IMAGE_IMPORT_BY_NAME *)(base + names->u1.AddressOfData);
            if (strcmp((char *)n->Name, name) != 0) continue;
            *real = (void *)slots->u1.Function;
            DWORD to = (DWORD)mine;
            write_at((DWORD)&slots->u1.Function, (BYTE *)&to, 4);
        }
    }
}

static DWORD build(void)    // the program's PE time stamp, 0 if it is not where the game always is
{
    BYTE *base = (BYTE *)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    return (DWORD)base == 0x400000 ? nt->FileHeader.TimeDateStamp : 0;
}

// ---- the one function the game asks faultrep.dll for, passed on to Windows' own file --------------------------------

extern "C" int WINAPI p_ReportFault(void *exception, DWORD how)
{
    typedef int (WINAPI *Report)(void *, DWORD);
    static Report real;
    if (!real) {
        char path[MAX_PATH];
        UINT n = GetSystemDirectoryA(path, MAX_PATH);    // SysWOW64 for a 32-bit program
        strcpy_s(path + n, MAX_PATH - n, "\\faultrep.dll");
        HMODULE windows = LoadLibraryA(path);
        if (windows) real = (Report)GetProcAddress(windows, "ReportFault");
    }
    return real ? real(exception, how) : 1;    // (1: frrvErr, "nothing was reported")
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD why, LPVOID)
{
    if (why == DLL_PROCESS_DETACH && build() == 1369838862 && !done) give_up();
    if (why != DLL_PROCESS_ATTACH) return TRUE;
    self = h;
    loaded = GetTickCount();
    DisableThreadLibraryCalls(h);
    if (build() == 1433259298) {
        log_line("Tropico 4, GOG build recognised", "");
        patch_gog();
    } else if (build() == 1369838862) {
        log_line("Tropico 4, Steam build recognised", "");
        hook("GetSystemTimeAsFileTime", (void *)my_time, (void **)&real_time);
        hook("GetStartupInfoA", (void *)my_info, (void **)&real_info);
        hook("GetCommandLineA", (void *)my_line, (void **)&real_line);
    }
    return TRUE;
}
