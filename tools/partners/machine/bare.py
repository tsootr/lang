"""Runs a program for `none-x64` as a process, and prints the lines that it wrote.

    bare.py [--gdb <file>] <start value>…

It runs up to the first instruction that a process can't use: the one that turns interrupts off
when the processor stops. `gdb` starts it, sees it stop, and copies its memory, where
`screen.tsr` has put the lines. `--gdb` names a file with commands to run before.
"""

import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from struct import unpack_from

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from image import segments, without_addresses

PROGRAM = "target/none-x64/debug/app"
MARK = (0x5EE5C4EE5EE5C4EE).to_bytes(8, "little")


def run(start, script):
    data = next(s for s in segments(PROGRAM) if s.flags & 2)
    memory = f"memory.{start}"
    gdb = ["gdb", "-nx", "-q", "-batch", "-iex", "set debuginfod enabled off"]
    gdb += ["-iex", "set auto-load off"]
    commands = ["starti", f"set $rdi = {start}"]
    commands += [f"source {script}"] if script else []
    commands += ["continue", "x/i $pc"]
    commands += [f"dump binary memory {memory} {data.address} {data.address + data.size}"]
    for c in commands:
        gdb += ["-ex", c]
    done = subprocess.run(gdb + [PROGRAM], capture_output=True, text=True, timeout=100)
    said = done.stdout + done.stderr
    if not os.path.exists(memory):
        return f"gdb copied no memory:\n{said}"
    dump = open(memory, "rb").read()
    # The stacks can have the mark too, without a length behind it.
    wrote = None
    for at in range(0, len(dump) - 16, 8):
        if dump[at : at + 8] == MARK:
            size = unpack_from("<q", dump, at + 8)[0]
            if 1 <= size <= 60_000:
                wrote = dump[at + 16 : at + 16 + size].decode(errors="replace")
    if wrote is None:
        return f"it wrote nothing:\n{said}"
    return wrote if "<{halt}>:\tcli" in said else f"{wrote}it didn't stop the processor:\n{said}"


def main():
    args = sys.argv[1:]
    script = None
    if args[0] == "--gdb":
        script, args = args[1], args[2:]
    with ThreadPoolExecutor(4) as pool:
        for start, text in zip(args, pool.map(lambda n: run(n, script), args)):
            print(f"== {start}\n{without_addresses(text)}", end="")


main()
