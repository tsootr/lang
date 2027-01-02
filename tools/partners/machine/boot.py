"""Boots a program for `none-x64` in QEMU, and prints what it writes to the serial port.

    boot.py [--release] [--traps] [--times <n>] [--sorted] <start value>…

`boot/boot.S` is the loader. With `--traps`, the processor interrupts the program after every
instruction. `--times` boots it so often, and each boot has to write the same. `--sorted` is for
tasks that end in any order.
"""

import os
import subprocess
import sys
import threading
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from image import entry, segments, without_addresses, without_depths

# The bytes that a program may write.
MOST = 1_000_000


def loader(program, start, traps):
    """The file for the emulator: the loader with the program in it."""
    parts = segments(program)
    first = min(s.load_address for s in parts)
    end = max(s.load_address + s.size for s in parts)
    image = bytearray()
    for s in parts:
        if s.bytes:
            at = s.load_address - first
            image.extend(bytes(max(0, at + len(s.bytes) - len(image))))
            image[at : at + len(s.bytes)] = s.bytes
    folder = f"boot-{os.path.basename(os.path.dirname(program))}-{start}-{int(traps)}"
    os.makedirs(folder, exist_ok=True)
    open(f"{folder}/image.bin", "wb").write(image)
    numbers = {
        "IMAGE_AT": first,
        "IMAGE_SIZE": len(image),
        "ZERO_SIZE": end - first - len(image),
        "ENTRY": entry(program),
        "START": start,
        "TRAPS": int(traps),
    }
    given = [x for name, n in numbers.items() for x in ("--defsym", f"{name}={n:#x}")]
    assembler = ["as", "--32", *given, "-o", "boot.o", f"{HERE}/boot/boot.S"]
    subprocess.run(assembler, cwd=folder, check=True)
    linker = ["ld", "-m", "elf_i386", "-Ttext=0x4000000", "-o", "boot.elf", "boot.o"]
    subprocess.run(linker, cwd=folder, check=True, stderr=subprocess.DEVNULL)
    return f"{folder}/boot.elf"


def boot(file):
    # The same on every computer: no hardware runs the instructions. Translated code may take 64 MB:
    # without this, a program that hangs takes 40 MB more each second, and many run at once.
    emulator = ["qemu-system-x86_64", "-accel", "tcg,tb-size=64", "-nodefaults", "-display", "none"]
    emulator += ["-no-reboot", "-device", "isa-debug-exit,iobase=0xf4,iosize=4"]
    emulator += ["-serial", "stdio", "-kernel", file]
    with subprocess.Popen(emulator, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE) as running:
        ended = threading.Event()

        def stop():
            ended.set()
            running.kill()

        timer = threading.Timer(60, stop)
        timer.start()
        # A program with a mistake can write forever.
        said = running.stdout.read(MOST)
        is_endless = len(said) == MOST
        if is_endless:
            running.kill()
        status = running.wait()
        timer.cancel()
    text = said.decode(errors="replace")
    if is_endless:
        return text[:2000] + "\nit writes without an end\n"
    if ended.is_set():
        return text + "it doesn't end\n"
    return f"{text}exit status: {status}\n"


def main():
    args = sys.argv[1:]
    mode, traps, times, is_sorted = "debug", False, 1, False
    while args[0].startswith("--"):
        flag = args.pop(0)
        if flag == "--release":
            mode = "release"
        elif flag == "--traps":
            traps = True
        elif flag == "--sorted":
            is_sorted = True
        elif flag == "--times":
            times = int(args.pop(0))
        else:
            sys.exit(f"unknown option {flag}")
    program = f"target/none-x64/{mode}/app"
    files = [loader(program, int(n), traps) for n in args]
    # Twice as many emulators as processors: the timer interrupts other places when one waits.
    with ThreadPoolExecutor(2 * (os.cpu_count() or 1) if times > 1 else 4) as pool:
        said = list(pool.map(boot, [f for f in files for _ in range(times)]))
    for i, start in enumerate(args):
        texts = said[i * times : (i + 1) * times]
        for n, text in enumerate(texts):
            if text != texts[0]:
                sys.exit(f"boot {n} wrote something else:\n{text}\ninstead of\n{texts[0]}")
        shown = without_depths(without_addresses(texts[0]))
        if is_sorted:
            shown = "".join(sorted(shown.splitlines(keepends=True)))
        print(f"== {start}\n{shown}", end="")


main()
