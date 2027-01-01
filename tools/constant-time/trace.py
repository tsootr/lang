#!/usr/bin/env python3
"""Checks that a program does the same whatever the secret is.

    trace.py PROGRAM

Runs PROGRAM (`secrets.tsr`, built with `--release`) with several secrets, one instruction at a
time, and compares which instructions it executes between the lines `start` and `stop`. A branch
that depends on a secret makes them differ. Only for Linux on x86-64.
"""

import ctypes
import multiprocessing
import os
import signal
import struct
import sys

TRACEME, PEEKDATA, CONT, SINGLESTEP, GETREGS, SYSCALL, SETOPTIONS = 0, 2, 7, 9, 12, 24, 0x4200
GETSIGINFO = 0x4202
TRACESYSGOOD, TRACECLONE, EXITKILL = 1, 8, 0x100000
NO_RANDOM_ADDRESSES = 0x0040000
WALL = 0x40000000

libc = ctypes.CDLL(None, use_errno=True)
libc.ptrace.argtypes = [ctypes.c_long, ctypes.c_long, ctypes.c_void_p, ctypes.c_void_p]
libc.ptrace.restype = ctypes.c_long
regs = (ctypes.c_ulonglong * 27)()

BASE = b"0123456789abcdef0123456789abcdef"


def ptrace(what, thread, data=0):
    if libc.ptrace(what, thread, None, data) < 0:
        raise OSError(ctypes.get_errno(), f"ptrace {what}")


def written(memory):
    """What the system call at hand writes, when it is `write`."""
    number, fd, at, size = regs[15], regs[14], regs[13], regs[12]
    return os.pread(memory, min(size, 64), at) if number == 1 and fd == 1 else b""


def trace(program, secret):
    """The addresses of the instructions between the two lines."""
    child = os.fork()
    if child == 0:
        libc.personality(NO_RANDOM_ADDRESSES)
        libc.ptrace(TRACEME, 0, None, None)
        null = os.open("/dev/null", os.O_WRONLY)
        os.dup2(null, 1)
        env = {"TSOOTR_WORKERS": "1", **{k: v for k, v in os.environ.items() if k == "TSOOTR_CPU"}}
        os.execve(program, [program, secret.hex()], env)
    os.waitpid(child, 0)
    ptrace(SETOPTIONS, child, TRACESYSGOOD | TRACECLONE | EXITKILL)
    memory = os.open(f"/proc/{child}/mem", os.O_RDONLY)
    ptrace(SYSCALL, child)
    steps, follows = [], None
    while True:
        thread, status = os.waitpid(-1, WALL)
        if os.WIFEXITED(status) or os.WIFSIGNALED(status):
            if thread == child:
                raise RuntimeError(f"{program} ended before the line `stop`")
            continue
        stopped = os.WSTOPSIG(status)
        passed_on = 0
        if stopped == signal.SIGTRAP | 0x80:
            ptrace(GETREGS, thread, ctypes.addressof(regs))
            text = written(memory)
            if text.startswith(b"start") and follows is None:
                follows = thread
            elif text.startswith(b"stop"):
                os.kill(child, signal.SIGKILL)
                os.waitpid(child, WALL)
                os.close(memory)
                return steps
        elif stopped == signal.SIGTRAP:
            if thread == follows:
                ptrace(GETREGS, thread, ctypes.addressof(regs))
                steps.append(regs[16])
                if os.pread(memory, 2, regs[16]) == b"\x0f\x05":
                    ptrace(SYSCALL, thread)
                    continue
        elif stopped != signal.SIGSTOP:
            passed_on = stopped
        ptrace(SINGLESTEP if thread == follows else SYSCALL, thread, passed_on)


def main():
    program = os.path.abspath(sys.argv[1])
    if not os.access(program, os.X_OK):
        sys.exit(f"{program} isn't a program")
    secrets = [BASE, b"\0" * 32, b"\xff" * 32, b"X" + BASE[1:], BASE[:-1] + b"X", BASE[:16] + b"\0" * 16]
    secrets += [bytes((i * 73 + n * 151 + 29) % 256 for i in range(32)) for n in range(4)]
    with multiprocessing.Pool(min(4, os.cpu_count())) as pool:
        first, *others = pool.starmap(trace, [(program, s) for s in secrets], chunksize=1)
    if len(first) < 1000:
        sys.exit(f"only {len(first)} instructions: the program doesn't do what it should")
    for s, other in zip(secrets[1:], others):
        if other != first:
            at = next((i for i, (a, b) in enumerate(zip(first, other)) if a != b), min(len(first), len(other)))
            place = first[max(at - 1, 0)]
            sys.exit(f"the secret {s.hex()} takes another way after {at} instructions, at {place:#x}")
    print(f"{len(secrets)} secrets, the same {len(first)} instructions")


if __name__ == "__main__":
    main()
