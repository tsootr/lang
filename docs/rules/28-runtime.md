# Runtime

What every program contains: tasks, memory and panics while it runs. The [reference](../reference/runtime.md) explains it. How the runtime does this isn't fixed and can change with every version. In which order values are destroyed is in [the life of a value](20-life-of-a-value.md).

## Tasks

### R2801 A program has several workers

A worker is a thread that runs tasks. There are as many as the computer has processors, or as many as the variable `TSOOTR_WORKERS` says.

### R2802 A task that computes gives way to others

It needn't call anything for that.

### R2803 A task that waits leaves its worker to others

This holds for input and output, too: a call looks as if it blocked, and only its task waits.

### R2804 The order in which tasks run isn't fixed

### R2805 `TSOOTR_IO` chooses how files are read on Linux

`epoll` uses helper threads, and `uring` the kernel. Without it, the kernel does it in a program with two or more workers, if it can.

## The end of a program

### R2806 The exit status of a program

| Status | Meaning |
|---|---|
| 0 | `main` returned |
| 1 | `main` returned an error, or a deadlock (R2812) |
| 2 | wrong arguments, with `cli.parse_or_exit` |
| 101 | a panic |
| 134 | a fatal error |

`os.exit(n)` ends it with another one.

### R2807 An error of `main` is printed

Its message and those of its causes go to standard error.

### R2808 The report of a panic

It has the message, then a line for each active function, with the innermost first. Functions of the standard library are left out. At most 100 are shown.

```text
panic: index 5 is out of bounds for length 3
  at src/main.tsr:2:5 in `third`
  at src/main.tsr:6:13 in `main`
```

### R2812 A deadlock ends the program

When every task waits for another one, nothing can go on. The program says so, with the place where each task waits, and ends with status 1. No `defer` and no `drop` runs.

### R2809 A fatal error ends the program at once

No `defer` and no `drop` runs. These are fatal: a stack that is used up, no more memory, and a second panic (R2012).

### R2810 A signal cancels the program

SIGINT and SIGTERM cancel `main`, which cleans up. A second signal, or the end of the time in `TSOOTR_SHUTDOWN_GRACE`, ends it at once.

- Planned: today, the signal ends the program at once.

### R2811 A program can show its tasks

`tsootr debug dump <pid>` shows each task and where it waits, and `TSOOTR_TRACE=tasks` when tasks start and end.

- Planned: both.
