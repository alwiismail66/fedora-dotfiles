#!/usr/bin/python3
"""Read the XKB Caps Lock indicator without changing keyboard state."""
import ctypes as C
import sys
try:
    x = C.CDLL('libX11.so.6')
    x.XOpenDisplay.argtypes = [C.c_char_p]
    x.XOpenDisplay.restype = C.c_void_p
    x.XInternAtom.argtypes = [C.c_void_p, C.c_char_p, C.c_int]
    x.XInternAtom.restype = C.c_ulong
    x.XkbGetNamedIndicator.argtypes = [C.c_void_p, C.c_ulong, C.POINTER(C.c_int), C.POINTER(C.c_int), C.c_void_p, C.c_void_p]
    x.XCloseDisplay.argtypes = [C.c_void_p]
    display = x.XOpenDisplay(None)
    if not display:
        sys.exit(2)
    atom = x.XInternAtom(display, b'Caps Lock', 1)
    state = C.c_int()
    ok = atom and x.XkbGetNamedIndicator(display, atom, None, C.byref(state), None, None)
    x.XCloseDisplay(display)
    if not ok:
        sys.exit(3)
    print('on' if state.value else 'off')
except (OSError, AttributeError):
    sys.exit(4)
