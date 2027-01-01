# How gdb shows the values of a Tsootr program.
import os

import gdb

# Values can contain each other in a circle: how deep to look, and how many
# values to show at once.
DEPTH = 8
VALUES = 2000


class Shown:
    """A value as text, the way Tsootr writes it."""

    depth = 0
    count = 0

    def __init__(self, value, text):
        self.value = value
        self.text = text

    def to_string(self):
        if Shown.depth == 0:
            Shown.count = 0
        Shown.count += 1
        if Shown.depth >= DEPTH or Shown.count > VALUES:
            return "..."
        Shown.depth += 1
        try:
            return self.text(self.value)
        except gdb.error:
            # Such as an address without memory.
            return "<no value>"
        finally:
            Shown.depth -= 1


def one(value):
    return value.format_string(symbols=False)


def quoted(text, mark):
    out = []
    for c in text:
        if c in ("\\", mark):
            out.append("\\" + c)
        elif c == "\n":
            out.append("\\n")
        elif c == "\t":
            out.append("\\t")
        elif c == "\r":
            out.append("\\r")
        else:
            out.append(c if c.isprintable() else "\\u{%x}" % ord(c))
    return mark + "".join(out) + mark


def most():
    n = gdb.parameter("print elements")
    return VALUES if n is None else n


def content(v):
    """The first bytes, and whether there are more."""
    size = int(v["len"])
    n = min(size, most())
    if n <= 0:
        return b"", size > 0
    data = gdb.selected_inferior().read_memory(int(v["at"]), n)
    return bytes(data), size > n


def text(v):
    data, more = content(v)
    # The end can be inside a letter.
    shown = data.decode("utf-8", "ignore" if more else "replace")
    return quoted(shown, '"') + ("..." if more else "")


def raw(v):
    data, more = content(v)
    shown = "".join(chr(b) if 32 <= b < 127 and b not in (34, 92) else "\\x%02x" % b for b in data)
    return 'b"' + shown + '"' + ("..." if more else "")


def items(v):
    size = int(v["len"])
    n = max(0, min(size, most()))
    shown = [one((v["at"] + i).dereference()) for i in range(n)]
    return "[" + ", ".join(shown + (["..."] if size > n else [])) + "]"


def parts(v):
    return "(" + ", ".join(one(v[f]) for f in v.type.fields()) + ")"


def variant(v):
    name = str(v["tag"])
    fields = v[name].type.fields()
    return name + (parts(v[name]) if fields else "")


def owner(name):
    def shown(v):
        return "%s(%s)" % (name, one(v["value"].dereference()))

    return shown


def weak(v):
    # The value may be gone.
    return "WeakPtr(%#x)" % int(v["value"])


def function(v):
    at = int(v["code"])
    block = gdb.block_for_pc(at)
    name = block.function.name if block and block.function else "%#x" % at
    return "fn " + name


NAMES = {"Str": text, "Bytes": raw}
STARTS = {
    "List<": items,
    "SinglePtr<": owner("SinglePtr"),
    "SharedPtr<": owner("SharedPtr"),
    "SyncSharedPtr<": owner("SyncSharedPtr"),
    "CheckedPtr<": owner("CheckedPtr"),
    "WeakPtr<": weak,
    "fn(": function,
    "(": parts,
}
NUMBERS = {"Int8", "UInt8"}


def look_up(value):
    ty = value.type.strip_typedefs()
    name = ty.name
    if name is None:
        return None
    if name == "Char":
        return Shown(value, lambda v: quoted(chr(int(v)), "'"))
    if name in NUMBERS:
        return Shown(value, lambda v: str(int(v)))
    if ty.code != gdb.TYPE_CODE_STRUCT:
        return None
    if name in NAMES:
        return Shown(value, NAMES[name])
    for start, how in STARTS.items():
        if name.startswith(start):
            return Shown(value, how)
    fields = ty.fields()
    if fields and fields[0].name == "tag" and fields[0].type.name == name:
        return Shown(value, variant)
    return None


look_up.name = "tsootr"
here = gdb.current_objfile()
(here or gdb).pretty_printers.append(look_up)

# The program names its source files as seen from its package. `tsootr build`
# writes the program to `target/debug` there.
if here:
    package = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(here.filename))))
    if os.path.isfile(os.path.join(package, "tsootr.toml")):
        gdb.execute('directory "%s"' % package, to_string=True)
