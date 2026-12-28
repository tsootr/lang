# The runtime

What a program contains besides its own code. This page explains it. The exact rules are in [runtime](../rules/28-runtime.md) (`R28xx`).

Every program has a small runtime, which is written in Tsootr: it runs tasks, waits for input and output, gives out memory and reports panics. There is no virtual machine and no garbage collector.

## Tasks

A task has a stack of its own and runs on a worker, which is a thread. There is a worker for each processor (R2801), and one that has nothing to do takes tasks from the others. When a task waits, for a channel, a timer or a file, its worker runs another one (R2803). So code that waits looks like any other code.

A task that only computes gives way from time to time (R2802). Don't rely on an order: it can differ in each run (R2804).

## Panics

A panic leaves every function of its task (R0758) and destroys what is in scope (R2009). When nothing stops it, the program prints a report (R2808) and ends with status 101 (R2806):

```text
panic: index 5 is out of bounds for length 3
  at src/main.tsr:2:5 in `third`
  at src/main.tsr:6:13 in `main`
```

A fatal error ends the program at once, without `defer` and `drop` (R2809). An example is a recursion that doesn't end.

## Variables of the environment

| Variable | Effect |
|---|---|
| `TSOOTR_WORKERS` | how many workers there are (R2801) |
| `TSOOTR_IO` | who reads files on Linux: `epoll` or `uring` (R2805) |
| `TSOOTR_SHUTDOWN_GRACE` | how long a program can clean up after a signal (R2810, *planned*) |
| `TSOOTR_TRACE=tasks` | shows when tasks start and end (R2811, *planned*) |

*Planned* as well: `TSOOTR_BACKTRACE`, `TSOOTR_ALLOC_STATS`, `TSOOTR_GPU` and `TSOOTR_GPU_TUNE`.
