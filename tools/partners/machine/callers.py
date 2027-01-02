# In `gdb`: from one instruction to the next, the callers stay the same, or a call comes or goes.
import gdb
def callers():
    f, out = gdb.newest_frame(), []
    while f is not None:
        out.append(f.pc())
        f = f.older()
    return out[1:], gdb.newest_frame().name()
gdb.execute('set scheduler-locking step')
old, name = callers()
wrong = []
for n in range(1500):
    gdb.execute('stepi', to_string=True)
    new, now = callers()
    # The start of a new task has no caller, and no place before it.
    fine = new == old or new[1:] == old or old[1:] == new
    if not fine and name != '{switch}' and now != '{switch}':
        wrong.append((name, now))
    old, name = new, now
print('wrong:', wrong)
