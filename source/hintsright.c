// HintsRight: puts the game's button hints back on the right. MIT License, Copyright (c) 2026 DatSavageCactus
//
// GTA VI 1.0.2.1 can lay its button hints out on the right or on the left of the screen. Sometimes it changes to the left in the
// middle of a session and stays there, over the minimap. Which change does it isn't known, so this looks at the result: the box the
// hints are in has its place across (+0x60: 0 left, 2 right), the one inside it that and its margins (+0x30 left, +0x38 right), and
// the stack inside that one its place across too. All three have to change: with the stack left out, the hints end up mid screen.
// Read from the running game, broken and right, 2026-12-30. Four times a second, on the script thread, it looks whether they are
// in the left layout, whole or in part. Only then it sets them as in the right one and has the game lay them out again.
// Each time goes in HintsRight.log, to find out what does it.
// Widget layout: VISE's docs/re-deep/ui-widget-trees-1.0.2.1.md.
#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define SCREEN 0x74F2870     // the top of the hints' own tree, part of the game's image
#define K_SCREEN 0x6310BD0   // kinds, by vtable
#define K_BOX 0x6312440
#define K_INNER 0x6310470
#define K_STACK 0x631AD00
#define ID_BOX 0x07D0E461    // +0x134
#define ID_INNER 0x817F94DE
#define ID_STACK 0xF26B8A3A
#define UI_LOCK 0xAAD44E0
#define LOCK 0x4B40
#define UNLOCK 0x4D9DAB0
#define SIZE_AGAIN 0x66A450  // (widget): it has to be measured again
#define PLACE_AGAIN 0x66A390 // (widget): it has to be placed again
#define SHOW 0xB844A0        // (widget, bool)
static const struct { uint32_t at; uint8_t is[16]; } CODE[] = {
  {LOCK, {0x41,0x57,0x41,0x56,0x56,0x57,0x55,0x53,0x48,0x83,0xEC,0x28,0x8B,0x69,0x1C,0x48}},
  {UNLOCK, {0x48,0x8B,0x01,0xFF,0x49,0x10,0x75,0x2A,0x49,0xB8,0x00,0x00,0x00,0x00,0xFF,0xFF}},
  {SIZE_AGAIN, {0x56,0x48,0x83,0xEC,0x20,0x48,0x89,0xCE,0x48,0x8B,0x49,0x70,0xBA,0x00,0x02,0x00}},
  {PLACE_AGAIN, {0x56,0x48,0x83,0xEC,0x20,0x48,0x89,0xCE,0x48,0x8B,0x49,0x70,0xBA,0x00,0x08,0x00}},
};
static const uint8_t B_SHOW[16] = {0x56,0x48,0x83,0xEC,0x20,0x38,0x91,0x54,0x01,0x00,0x00,0x75,0x06,0x48,0x83,0xC4};

static HMODULE self;
static uint8_t *game;
static void (*say)(const char *);
static BOOL (*mem_read)(const void *, void *, size_t);
static void (*script_wait)(uint32_t);
static void (*script_off)(HMODULE);
static HANDLE file = INVALID_HANDLE_VALUE;
static int on, lines;

static void note(const char *s) {
  if (lines++ > 400) return;
  SYSTEMTIME t; char l[300]; DWORD n; GetLocalTime(&t);
  int k = snprintf(l, sizeof l, "%02d:%02d:%02d %s\r\n", t.wHour, t.wMinute, t.wSecond, s);
  if (file != INVALID_HANDLE_VALUE) WriteFile(file, l, (DWORD)(k < (int)sizeof l ? k : (int)sizeof l - 1), &n, NULL);
  snprintf(l, sizeof l, "HintsRight: %s", s); say(l);
}

typedef struct { uint8_t *box, *inner, *stack; float edge, across, left, right; uint32_t box_h, inner_h, stack_h; } Seen; // edge: the hints' right side
static int get(const void *at, void *out, size_t n) { return at && mem_read(at, out, n); }
#define AT(b, o, t) (*(t *)((b) + (o)))

static int only_child(uint8_t *of, uint8_t *b, uint8_t **child, uint8_t *c) { // b: of's bytes, c: gets the child's
  uint8_t *list = AT(b, 0x170, uint8_t *);
  return AT(b, 0x16C, uint32_t) == 1 && get(list, child, 8) && get(*child, c, 0x180) && AT(c, 0x70, uint8_t *) == of;
}
// Where the hints are now. False when anything isn't as it was read: then nothing is touched.
static int look(Seen *s) {
  uint8_t b[2][0x180], *w = game + SCREEN, *next; int i = 0;
  if (!get(w, b[0], 0x180) || AT(b[0], 0, uint8_t *) != game + K_SCREEN || AT(b[0], 0x70, void *)) return 0;
  s->across = AT(b[0], 0x98, float);
  for (int deep = 0; deep < 3; deep++, i ^= 1, w = next) if (!only_child(w, b[i], &next, b[i ^ 1])) return 0;
  uint8_t *box = b[i], *inner = b[i ^ 1];
  if (AT(box, 0, uint8_t *) != game + K_BOX || AT(box, 0x134, uint32_t) != ID_BOX) return 0;
  s->box = w; s->box_h = AT(box, 0x60, uint32_t);
  if (!only_child(w, box, &s->inner, inner) || AT(inner, 0, uint8_t *) != game + K_INNER || AT(inner, 0x134, uint32_t) != ID_INNER) return 0;
  s->inner_h = AT(inner, 0x60, uint32_t); s->left = AT(inner, 0x30, float); s->right = AT(inner, 0x38, float);
  uint8_t *stack = b[i]; // the box's bytes aren't needed any more
  if (!only_child(s->inner, inner, &s->stack, stack) || AT(stack, 0, uint8_t *) != game + K_STACK || AT(stack, 0x134, uint32_t) != ID_STACK) return 0;
  s->stack_h = AT(stack, 0x60, uint32_t); s->edge = AT(stack, 0x120, float) + AT(stack, 0x98, float);
  return 1;
}
static int is_right(const Seen *s) { return s->box_h == 2 && s->inner_h == 2 && s->stack_h == 2 && s->left == 0; }
static int lr(uint32_t h) { return h == 0 || h == 2; }
static int is_left(const Seen *s) { // whole or in part
  return !is_right(s) && lr(s->box_h) && lr(s->inner_h) && lr(s->stack_h) && s->left >= 0 && s->right >= 0 && (s->left == 0 || s->right == 0);
}
static int moved(const Seen *s) { float d = s->across - s->right - s->edge; return d > -8 && d < 8; }

static int put_right(int again) { // on the script thread. 1: done, 0: not as expected any more, -1: it faulted
  void *lock = game + UI_LOCK; Seen s; int done = 0;
  ((void (*)(void *))(game + LOCK))(lock);
  __try {
    if (look(&s) && (again ? is_right(&s) : is_left(&s))) { // looked at again: under the lock the game can't change it meanwhile
      if (!again) {
        if (s.left > 0) { AT(s.inner, 0x38, float) = s.left; AT(s.inner, 0x30, float) = 0; }
        AT(s.stack, 0x60, uint32_t) = 2; AT(s.inner, 0x60, uint32_t) = 2; AT(s.box, 0x60, uint32_t) = 2;
      } else if (!memcmp(game + SHOW, B_SHOW, sizeof B_SHOW) && AT(s.box, 0x154, uint8_t) == 1) { // off and on in one go
        ((void (*)(void *, int))(game + SHOW))(s.box, 0); ((void (*)(void *, int))(game + SHOW))(s.box, 1);
      }
      uint8_t *all[3] = {s.stack, s.inner, s.box};
      for (int i = 0; i < 3; i++) { ((void (*)(void *))(game + SIZE_AGAIN))(all[i]); ((void (*)(void *))(game + PLACE_AGAIN))(all[i]); }
      done = 1;
    }
  } __except (EXCEPTION_EXECUTE_HANDLER) { done = -1; }
  ((void (*)(void *))(game + UNLOCK))(lock);
  return done;
}

static void run(void) {
  int was = -1, fixes = 0, row = 0, off = 0; ULONGLONG last = 0; char l[220];
  for (;;) {
    script_wait(250);
    if (off) continue;
    Seen s; int ok = look(&s), now = !ok ? 0 : is_right(&s) ? 2 : is_left(&s) ? 1 : 3;
    if (now != was) {
      if (!ok) note(was < 0 ? "the hints aren't there yet" : "the hints' box is gone or different: waiting");
      else {
        snprintf(l, sizeof l, "the hints are %s (right edge at %.0f of %.0f, places %u %u %u, margins %.0f and %.0f)", now == 2 ? "on the right" : now == 1 ? "ON THE LEFT" : "laid out in a way this doesn't know: left alone",
                 s.edge, s.across, s.box_h, s.inner_h, s.stack_h, s.left, s.right); note(l);
      }
      was = now;
    }
    if (now != 1) continue;
    ULONGLONG t = GetTickCount64();
    row = last && t - last < 5000 ? row + 1 : 0; last = t;
    if (row >= 10) { note("the game keeps putting them on the left: this stays off until the next start"); off = 1; continue; }
    int done = put_right(0);
    if (done < 0) { note("putting them back faulted: off until the next start"); off = 1; continue; }
    if (!done) continue;
    fixes++;
    script_wait(500);
    if (look(&s) && is_right(&s) && !moved(&s)) { // told, but not moved
      note("not moved yet: hiding and showing them once");
      if (put_right(1) < 0) { note("that faulted: off until the next start"); off = 1; continue; }
      script_wait(500);
    }
    ok = look(&s);
    snprintf(l, sizeof l, "put back, time %d: now %s, right edge at %.0f", fixes, !ok ? "gone" : is_right(&s) && moved(&s) ? "on the right" : "NOT on the right", ok ? s.edge : 0); note(l);
    was = -2;
  }
}

__declspec(dllexport) void ViceHookOnLoad(void) {
  if (on) return;
  HMODULE v = GetModuleHandleA("ViceHook.dll"); if (!v) return;
  say = (void *)GetProcAddress(v, "logLine"); if (!say) return;
  uint8_t *(*base)(void) = (void *)GetProcAddress(v, "getGameBase");
  void (*script_on)(HMODULE, void (*)(void)) = (void *)GetProcAddress(v, "scriptRegister");
  script_wait = (void *)GetProcAddress(v, "scriptWait"); script_off = (void *)GetProcAddress(v, "scriptUnregister"); mem_read = (void *)GetProcAddress(v, "memRead");
  if (!base || !script_on || !script_wait || !script_off || !mem_read) { say("HintsRight: needs a newer ViceHook, off"); return; }
  game = base(); if (!game) return;
  for (size_t i = 0; i < sizeof CODE / sizeof *CODE; i++) {
    uint8_t b[16];
    if (!mem_read(game + CODE[i].at, b, 16) || memcmp(b, CODE[i].is, 16)) { say("HintsRight: not the game build it knows, off"); return; }
  }
  on = 1;
  char f[MAX_PATH + 40]; DWORD n = GetModuleFileNameA(self, f, MAX_PATH); char *d = n && n < MAX_PATH ? strrchr(f, '\\') : NULL;
  if (d) { strcpy(d + 1, "HintsRight.log"); file = CreateFileA(f, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL); }
  note("HintsRight test 2 is on");
  script_on(self, run);
}

BOOL WINAPI DllMain(HINSTANCE m, DWORD why, LPVOID r) {
  if (why == DLL_PROCESS_ATTACH) { self = m; DisableThreadLibraryCalls(m); }
  else if (why == DLL_PROCESS_DETACH && !r && on) { script_off(self); if (file != INVALID_HANDLE_VALUE) CloseHandle(file); }
  return TRUE;
}
