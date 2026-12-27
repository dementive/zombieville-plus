/* A pretend gamepad and a pretend mouse for TEST COPIES of the game (never part of the mod, never loaded in the player's game).
   Loaded from Lua by tests/harness.lua (pad, mouse_to). It redirects some Windows calls of this one process: XInputGetState (gamepad),
   GetCursorPos, SetCursorPos, GetRawInputData... (so tests never move the player's real mouse). What they answer stands in <lab>/pad.txt:
       mouse_x mouse_y  connected buttons left_trigger right_trigger  lx ly rx ry        (mouse_x -1 = no pretend mouse)
   Build: gcc -shared -O2 -s -o testpad.dll testpad.c -luser32 */
#include <windows.h>
#include <stdio.h>
#include <string.h>
typedef struct { DWORD packet; WORD buttons; BYTE lt, rt; SHORT lx, ly, rx, ry; } STATE;
static HANDLE file = INVALID_HANDLE_VALUE;
static HWND win;
static int mx = -1, my, on, bt, lt, rt, ax[4];
static DWORD packet;
static BOOL (WINAPI *real_get)(POINT *);
static BOOL (WINAPI *real_set)(int, int);

#define MAGIC 0x7E57
static volatile int rawx, rawy;
static UINT (WINAPI *real_raw)(HRAWINPUT, UINT, LPVOID, PUINT, UINT);
static UINT WINAPI raw(HRAWINPUT h, UINT what, LPVOID to, PUINT size, UINT head) {
  RAWINPUT r;
  if ((ULONGLONG)h != MAGIC) return real_raw(h, what, to, size, head);
  if (!to) { *size = sizeof r; return 0; }
  memset(&r, 0, sizeof r); r.header.dwType = RIM_TYPEMOUSE; r.header.dwSize = sizeof r;
  r.data.mouse.lLastX = rawx; r.data.mouse.lLastY = rawy;
  memcpy(to, &r, sizeof r); return sizeof r;
}
static BOOL CALLBACK each(HWND h, LPARAM p) {
  DWORD pid; char c[64];
  GetWindowThreadProcessId(h, &pid); GetClassNameA(h, c, 64);
  if (pid == GetCurrentProcessId() && !strcmp(c, "UnrealWindow")) { win = h; return FALSE; }
  return TRUE;
}
static void look(void) {
  char b[200]; DWORD n = 0; int v[10];
  if (file == INVALID_HANDLE_VALUE) return;
  SetFilePointer(file, 0, 0, FILE_BEGIN);
  if (!ReadFile(file, b, 199, &n, 0) || !n) return;
  b[n] = 0;
  if (sscanf(b, "%d %d %d %d %d %d %d %d %d %d", v, v+1, v+2, v+3, v+4, v+5, v+6, v+7, v+8, v+9) != 10) return;
  if (v[0] >= 0 && (v[0] != mx || v[1] != my)) { /* glide there like a hand does: one big jump is only half noticed by the game */
    static int fx, fy, tx = -1, ty, i;
    int ox, oy;
    if (mx < 0) { mx = v[0]; my = v[1] - 40; }
    ox = mx; oy = my;
    if (tx != v[0] || ty != v[1]) { fx = mx; fy = my; tx = v[0]; ty = v[1]; i = 0; }
    i++; mx = fx + (tx - fx) * i / 12; my = fy + (ty - fy) * i / 12;
    if (!win) EnumWindows(each, 0);
    if (win) { /* the game listens to one of two kinds of mouse messages, depending on its mood: send both */
      PostMessageA(win, WM_MOUSEMOVE, 0, MAKELPARAM(mx, my));
      rawx = mx - ox; rawy = my - oy; PostMessageA(win, WM_INPUT, 0, MAGIC);
    }
    Sleep(10);
  }
  if (v[2] != on) { if (!win) EnumWindows(each, 0); on = v[2]; if (win) PostMessageA(win, WM_DEVICECHANGE, 7, 0); } /* the game asks again who is plugged in */
  bt = v[3]; lt = v[4]; rt = v[5]; memcpy(ax, v + 6, sizeof ax);
}
static DWORD WINAPI get_state(DWORD user, STATE *s) {
  if (user) return ERROR_DEVICE_NOT_CONNECTED;
  if (!on) return ERROR_DEVICE_NOT_CONNECTED;
  s->packet = ++packet; s->buttons = (WORD)bt; s->lt = (BYTE)lt; s->rt = (BYTE)rt;
  s->lx = (SHORT)ax[0]; s->ly = (SHORT)ax[1]; s->rx = (SHORT)ax[2]; s->ry = (SHORT)ax[3];
  return 0;
}
static BOOL WINAPI get_cursor(POINT *p) {
  if (mx < 0) return real_get(p);
  if (!win) EnumWindows(each, 0);
  p->x = mx; p->y = my;
  return ClientToScreen(win, p);
}
static BOOL WINAPI set_cursor(int x, int y) { return TRUE; } /* the player's real mouse stays where it is */

static HWND (WINAPI *real_under)(POINT);
static HWND WINAPI under(POINT p) { return mx < 0 || !win ? real_under(p) : win; } /* the game asks whose window the mouse is over */
static BOOL WINAPI track(void *x) { return TRUE; } /* Windows sees no mouse over the hidden window and would keep telling the game that it left */
static DWORD WINAPI watch(void *x) { for (;;) { look(); Sleep(5); } return 0; }
static void swap(void **slot, void *fn) { DWORD o; VirtualProtect(slot, 8, PAGE_READWRITE, &o); *slot = fn; VirtualProtect(slot, 8, o, &o); }
__declspec(dllexport) int start(void *L) {
  static int done; int hits = 0;
  char *base = (char *)GetModuleHandleA(0), *cmd = GetCommandLineA(), path[MAX_PATH], *a, *b;
  if (done) return 0;
  done = 1;
  a = strstr(cmd, "-UserDir=\""); if (!a) return 0;
  a += 10; b = strstr(a, "/user/"); if (!b || b - a > 200) return 0;
  sprintf(path, "%.*s/pad.txt", (int)(b - a), a);
  file = CreateFileA(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, 0, OPEN_EXISTING, 0, 0);
  IMAGE_NT_HEADERS *nt = (void *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
  IMAGE_IMPORT_DESCRIPTOR *d = (void *)(base + nt->OptionalHeader.DataDirectory[1].VirtualAddress);
  for (; d->Name; d++) {
    int x = !_stricmp(base + d->Name, "XINPUT1_3.dll"), u = !_stricmp(base + d->Name, "USER32.dll");
    if (!x && !u) continue;
    ULONGLONG *n = (void *)(base + d->OriginalFirstThunk); void **f = (void *)(base + d->FirstThunk);
    for (; *n; n++, f++) {
      if (x && (*n >> 63) && (*n & 0xffff) == 2) swap(f, get_state), hits++;
      if (u && !(*n >> 63)) {
        char *name = base + (DWORD)*n + 2;
        if (!strcmp(name, "GetCursorPos")) { real_get = *f; swap(f, get_cursor); hits++; }
        if (!strcmp(name, "WindowFromPoint")) { real_under = *f; swap(f, under); hits++; }
        if (!strcmp(name, "GetRawInputData")) { real_raw = *f; swap(f, raw); hits++; }
        if (!strcmp(name, "TrackMouseEvent")) { swap(f, track); hits++; }
        if (!strcmp(name, "SetCursorPos")) { real_set = *f; swap(f, set_cursor); hits++; }
      }
    }
  }
  CreateThread(0, 0, watch, 0, 0, 0);
  sprintf(path, "%.*s/pad_ok.txt", (int)(b - a), a);
  FILE *o = fopen(path, "w"); if (o) { fprintf(o, "%d %d", hits, file != INVALID_HANDLE_VALUE); fclose(o); }
  return 0;
}
