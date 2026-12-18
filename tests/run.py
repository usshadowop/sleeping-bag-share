#!/usr/bin/env python3
"""Runs the headless tests under Lua 5.1: lua5.1 on the PATH, else the lupa package (pip install lupa)."""
import os, shutil, subprocess, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lua = shutil.which("lua5.1")
if lua:
    code = "ROOT=[[%s]] dofile(ROOT..'/tests/run_tests.lua') os.exit(TEST_FAILURES == 0 and 0 or 1)" % root
    sys.exit(subprocess.call([lua, "-e", code]))
from lupa import lua51
rt = lua51.LuaRuntime()
rt.execute("ROOT=[[%s]]" % root)
rt.execute("dofile(ROOT..'/tests/run_tests.lua')")
sys.exit(0 if rt.eval("TEST_FAILURES") == 0 else 1)
