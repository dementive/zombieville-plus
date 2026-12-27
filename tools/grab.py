"""Fast pictures of a lab's window, even while it is parked off-screen. Standard library only.
grab(pid) -> (w, h, BGRA bytes); save_png(path, frame); strip(path, frames, cols) makes one picture of many frames."""
import ctypes, struct, zlib
from ctypes import wintypes as W
u, g = ctypes.WinDLL("user32"), ctypes.WinDLL("gdi32")
for f, res, args in ((u.GetDC, W.HDC, [W.HWND]), (u.ReleaseDC, W.INT, [W.HWND, W.HDC]), (u.PrintWindow, W.BOOL, [W.HWND, W.HDC, W.UINT]),
                     (u.GetClientRect, W.BOOL, [W.HWND, ctypes.c_void_p]), (u.IsWindowVisible, W.BOOL, [W.HWND]),
                     (u.GetWindowThreadProcessId, W.DWORD, [W.HWND, ctypes.c_void_p]),
                     (g.CreateCompatibleDC, W.HDC, [W.HDC]), (g.CreateCompatibleBitmap, W.HBITMAP, [W.HDC, W.INT, W.INT]),
                     (g.SelectObject, W.HGDIOBJ, [W.HDC, W.HGDIOBJ]), (g.DeleteObject, W.BOOL, [W.HGDIOBJ]), (g.DeleteDC, W.BOOL, [W.HDC]),
                     (g.GetDIBits, W.INT, [W.HDC, W.HBITMAP, W.UINT, W.UINT, ctypes.c_void_p, ctypes.c_void_p, W.UINT])):
    f.restype, f.argtypes = res, args
PROC = ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
u.EnumWindows.argtypes = [PROC, W.LPARAM]


def window(pid):
    best = [None, 0]
    def each(h, _):
        o = W.DWORD()
        u.GetWindowThreadProcessId(h, ctypes.byref(o))
        if o.value == pid and u.IsWindowVisible(h):
            r = W.RECT(); u.GetClientRect(h, ctypes.byref(r))
            if r.right * r.bottom > best[1]:
                best[:] = [h, r.right * r.bottom]
        return True
    u.EnumWindows(PROC(each), 0)
    return best[0]


def grab(pid, hwnd=None):
    h = hwnd or window(pid)
    if not h:
        raise RuntimeError("that game has no window (null mode?)")
    r = W.RECT(); u.GetClientRect(h, ctypes.byref(r))
    w, hh = r.right, r.bottom
    screen = u.GetDC(None); dc = g.CreateCompatibleDC(screen); bmp = g.CreateCompatibleBitmap(screen, w, hh)
    old = g.SelectObject(dc, bmp)
    u.PrintWindow(h, dc, 3)                       # client area only, including GPU-drawn content
    g.SelectObject(dc, old)
    head = ctypes.create_string_buffer(struct.pack("<IiiHHIIiiII", 40, w, -hh, 1, 32, 0, 0, 0, 0, 0, 0), 64)
    buf = ctypes.create_string_buffer(w * hh * 4)
    g.GetDIBits(dc, bmp, 0, hh, buf, head, 0)
    g.DeleteObject(bmp); g.DeleteDC(dc); u.ReleaseDC(None, screen)
    return w, hh, buf.raw


def half(f):
    """Half-size copy (every second pixel)."""
    w, h, b = f
    px = memoryview(b).cast("I")
    return w // 2, h // 2, b"".join(bytes(px[y * w:y * w + w // 2 * 2][::2]) for y in range(0, h // 2 * 2, 2))


def save_png(path, f, level=3):
    w, h, b = f
    rgb = bytearray(w * h * 3)
    rgb[0::3], rgb[1::3], rgb[2::3] = b[2::4], b[1::4], b[0::4]
    raw = b"".join(b"\0" + rgb[y * w * 3:(y + 1) * w * 3] for y in range(h))
    def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(path, "wb") as o:
        o.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, level)) + chunk(b"IEND", b""))


def strip(path, frames, cols=4):
    """Contact sheet, in reading order."""
    w, h, _ = frames[0]
    blank = bytes(w * 4)
    rows = []
    for i in range(0, len(frames), cols):
        group = frames[i:i + cols]
        for y in range(h):
            rows += [f[2][y * w * 4:(y + 1) * w * 4] for f in group] + [blank] * (cols - len(group))
    save_png(path, (w * cols, h * ((len(frames) + cols - 1) // cols), b"".join(rows)))
