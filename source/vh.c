// A pretend ViceHook for the test.
#include <windows.h>
#include <stdio.h>
#include <stdint.h>
uint8_t *vh_game; void (*vh_main)(void); void (*vh_tick)(DWORD);
__declspec(dllexport) void vh_set(uint8_t *g, void (*t)(DWORD)) { vh_game = g; vh_tick = t; }
__declspec(dllexport) void vh_run(void) { if (vh_main) vh_main(); }
__declspec(dllexport) int vh_has(void) { return vh_main != 0; }
__declspec(dllexport) void *getGameBase(void) { return vh_game; }
__declspec(dllexport) void logLine(const char *s) { printf("   %s\n", s); fflush(stdout); }
__declspec(dllexport) BOOL memRead(const void *a, void *o, size_t n) { SIZE_T d; return ReadProcessMemory(GetCurrentProcess(), a, o, n, &d) && d == n; }
__declspec(dllexport) void scriptRegister(HMODULE m, void (*f)(void)) { vh_main = f; }
__declspec(dllexport) void scriptUnregister(HMODULE m) { vh_main = 0; }
__declspec(dllexport) void scriptWait(DWORD ms) { vh_tick(ms); }
