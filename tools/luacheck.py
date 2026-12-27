"""Syntax-check Lua files without the game, using any Lua DLL on this PC.
Usage: python luacheck.py file-or-folder ...   (exit code 1 if anything fails)
The DLL is Lua 5.1 (LuaJIT) while UE4SS runs 5.4, so 5.4-only syntax (// & | <const>)
is reported as an error here even though it is legal in the game."""
import ctypes, os, sys
from pathlib import Path
DLL = os.environ.get("ZMOD_LUA_DLL", r"C:\Program Files\obs-studio\bin\64bit\lua51.dll")

class Lua:
    def __init__(self):
        L = self.lib = ctypes.CDLL(DLL)
        L.luaL_newstate.restype = ctypes.c_void_p
        L.lua_tolstring.restype = ctypes.c_char_p
        L.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
        L.luaL_loadbuffer.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t, ctypes.c_char_p]
        L.luaL_openlibs.argtypes = [ctypes.c_void_p]
        L.lua_pcall.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int]
        L.lua_settop.argtypes = [ctypes.c_void_p, ctypes.c_int]
        self.s = L.luaL_newstate(); L.luaL_openlibs(self.s)
    def _err(self):
        e = self.lib.lua_tolstring(self.s, -1, None); self.lib.lua_settop(self.s, 0)
        return (e or b"?").decode("utf-8", "replace")
    def check(self, src, name="chunk"):
        r = self.lib.luaL_loadbuffer(self.s, src, len(src), b"@" + name.encode())
        if r: return self._err()
        self.lib.lua_settop(self.s, 0)
    def run(self, src, name="chunk"):
        if self.lib.luaL_loadbuffer(self.s, src, len(src), b"@" + name.encode()) or self.lib.lua_pcall(self.s, 0, 0, 0):
            return self._err()

if __name__ == "__main__":
    lua, bad, n = Lua(), 0, 0
    for a in sys.argv[1:]:
        p = Path(a)
        for f in (sorted(p.rglob("*.lua")) if p.is_dir() else [p]):
            n += 1; e = lua.check(f.read_bytes(), f.name)
            if e: bad += 1; print("FAIL", f, "\n    ", e)
    print(f"{n} files checked, {bad} bad"); sys.exit(bool(bad))
