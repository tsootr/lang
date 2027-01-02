"""Checks that programs of earlier versions keep working.

    frozen.py <folder>

Below the folder is one for each version, and in those are groups of packages and of single
files. A package is checked and built, and its tests run. A single file writes what it says after
`// Output:`, as a debug and as a release build. Prints a line for each.
"""

import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

MANIFEST = '[package]\nname = "app"\nversion = "0.1.0"\nedition = "2026"\n'


class Failed(Exception):
    pass


def run(folder, command, **options):
    # With `CI`, a snapshot without a file is a failure.
    env = {**os.environ, "CI": "true"}
    done = subprocess.run(
        command, cwd=folder, env=env, capture_output=True, text=True, timeout=110, **options
    )
    if done.returncode != 0:
        raise Failed(f"{command}: {done.returncode}\n{done.stdout}{done.stderr}")
    return done.stdout


def tsootr(folder, *args):
    return run(folder, [os.environ["COMPILER"], *args])


def tests(folder):
    last = tsootr(folder, "test", "--integration").strip().splitlines()[-1]
    return last.split(" (")[0]


def package(source, folder):
    shutil.copytree(source, folder, ignore=shutil.ignore_patterns("target"))
    tsootr(folder, "check")
    # A library has no program.
    if os.path.exists(f"{folder}/src/main.tsr"):
        tsootr(folder, "build", "--release")
    return tests(folder)


def shown(text):
    """The lines after `// Output:`. Those in the comments of functions are other examples."""
    lines, inside = [], False
    for line in map(str.strip, text.splitlines()):
        if line.startswith("///"):
            continue
        if "// Output:" in line:
            inside = True
            first = line.split("// Output:", 1)[1].strip()
            lines += [first] if first else []
        elif inside and line.startswith("//"):
            lines.append(re.sub("^// ?", "", line))
        else:
            inside = False
    return lines


def single(source, folder):
    # Only a package has tests.
    os.makedirs(f"{folder}/src")
    open(f"{folder}/tsootr.toml", "w").write(MANIFEST)
    shutil.copy(source, f"{folder}/src/main.tsr")
    expected = shown(open(source).read())
    tsootr(folder, "build", "--release")
    for build, said in [
        ("debug", tsootr(folder, "run")),
        ("release", run(folder, ["target/release/app"])),
    ]:
        said = [line.rstrip() for line in said.splitlines()]
        if said != expected:
            raise Failed(f"the {build} build wrote {said}\ninstead of {expected}")
    return tests(folder)


def main():
    root = os.path.abspath(sys.argv[1])
    found = []
    for version in sorted(e.name for e in os.scandir(root) if e.is_dir()):
        for group in sorted(os.listdir(f"{root}/{version}")):
            at = f"{version}/{group}"
            found += [f"{at}/{name}" for name in sorted(os.listdir(f"{root}/{at}"))]

    def one(name):
        source, folder = f"{root}/{name}", os.path.abspath(f"frozen/{name}")
        try:
            return (package if os.path.isdir(source) else single)(source, folder)
        except (Failed, subprocess.TimeoutExpired) as e:
            return f"failed\n{e}"

    with ThreadPoolExecutor(4) as pool:
        for name, result in zip(found, pool.map(one, found)):
            print(f"{name}: {result}")


main()
