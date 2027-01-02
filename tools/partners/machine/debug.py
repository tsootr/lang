"""Prints what `gdb` shows of a program.

    debug.py [--release] [--script] [--workers <n>] <command>…

`--script` runs the script inside the program, which writes values as Tsootr does. Left out are
addresses, messages about threads, and the lines that `gdb` writes at each start.
"""

import os
import re
import subprocess
import sys

USUAL = ("[New LWP", "[Switching", "[Thread debugging", "Using host lib", "warning: Error dis")


def main():
    args = sys.argv[1:]
    mode, script, workers = "debug", "set auto-load python-scripts off", "1"
    while args[0].startswith("--"):
        flag = args.pop(0)
        if flag == "--release":
            mode = "release"
        elif flag == "--script":
            script = f"add-auto-load-safe-path {os.getcwd()}"
        elif flag == "--workers":
            workers = args.pop(0)
        else:
            sys.exit(f"unknown option {flag}")
    gdb = ["gdb", "-nx", "-q", "-batch", "-iex", "set debuginfod enabled off", "-iex", script]
    # The program writes to a file.
    before = ["set width 0", "set print thread-events off", "set args > /dev/null"]
    for c in before + args:
        gdb += ["-ex", c]
    env = {**os.environ, "TSOOTR_WORKERS": workers}
    program = os.path.abspath(f"target/{mode}/app")
    done = subprocess.run(gdb + [program], capture_output=True, text=True, env=env, timeout=100)
    for line in done.stdout.splitlines():
        line = line.replace(os.getcwd() + "/", "")
        line = re.sub(r"0x[0-9a-f]+ in |(?<=\d) at 0x[0-9a-f]+|Thread \d+ \S+ hit ", "", line)
        line = re.sub(r"\(LWP \d+\)|\(process \d+\)", "", line)
        if line and not line.startswith(USUAL):
            print(line)
    # Such as a table that it can't read. The source of the library is inside the compiler.
    for line in done.stderr.splitlines():
        is_odd = re.search("warning|dwarf|error", line, re.IGNORECASE)
        if is_odd and "No such file" not in line:
            print(f"gdb says: {line}")


main()
