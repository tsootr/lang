"""The file of a program for `none-x64`, as a loader reads it."""

from collections import namedtuple
from struct import unpack_from

# A part that is loaded. `size` is that in memory: what the file doesn't have is 0.
Segment = namedtuple("Segment", "flags address load_address size bytes")


def segments(file):
    data = open(file, "rb").read()
    found = []
    for n in range(data[56]):
        kind, flags, at, address, load_address, here, size = unpack_from("<IIQQQQQ", data, 64 + 56 * n)
        if kind == 1:
            found.append(Segment(flags, address, load_address, size, data[at : at + here]))
    return found


def entry(file):
    """The address of the first instruction."""
    return unpack_from("<Q", open(file, "rb").read(), 24)[0]


def without_addresses(text):
    """Without the address of an interrupt, which every change of the compiler moves."""
    lines = []
    for line in text.splitlines():
        before, mark, _ = line.partition("interrupted at 0x")
        lines.append(before + mark + "…" if mark else line)
    return "".join(line + "\n" for line in lines)


def without_depths(text):
    """Without what depends on how often a function fits on a stack."""
    lines = [line for line in text.splitlines() if "… and" not in line]
    return "".join(line + "\n" for n, line in enumerate(lines) if n == 0 or lines[n - 1] != line)
