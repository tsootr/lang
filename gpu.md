# GPU: `std/gpu`

> **Not frozen.** This module doesn't belong to [the core](https://github.com/tsootr/lang/blob/main/docs/rules/30-versions.md#the-core), and can change with every version.

Devices, memory, queues and launches for running [kernels](https://github.com/tsootr/book/blob/main/19-gpu-programming.md) on a graphics processor or an NPU. The same program runs on NVIDIA, AMD, Apple, Intel, Qualcomm and mobile GPUs, on Huawei Ascend NPUs (tile kernels), and in browsers with WebGPU. Ready-made operations for LLM inference are in [gpu/ops](gpu-ops.md).

Using a GPU goes through the `Gpu` capability. The lowercase name `gpu` gives free functions that use the current implementation: `gpu.best()` is `Gpu.best()` ([12](https://github.com/tsootr/book/blob/main/12-capabilities.md#standard-capabilities)). `main` holds `Gpu` as part of `Std`; looking for devices happens on first use, so a program that doesn't use the GPU pays nothing.

```tsootr
import std/gpu;
import std/gpu.{Device, Buffer, ReadBuffer, Queue, Grid, Graph, Backend, Feature, GpuError, CpuGpu};
```

```tsootr
@kernel
fn scale_add(a: Float32, x: Buffer<Float32>, y: Buffer<Float32>, mut out: Buffer<Float32>) -> () {
    val i = gpu.thread_id();
    if i < out.len() {
        out[i] = a * x[i] + y[i];
    }
}

val dev = try gpu.best();                           // in doc examples, a CPU device with every check on
val x = try dev.upload([1.0, 2.0, 3.0]);
val y = try dev.upload([10.0, 20.0, 30.0]);
mut out = try dev.alloc<Float32>(3);
val q = dev.queue();
q.launch(scale_add(2.0, x, y, &out), grid: Grid.threads(3));
println(try out.download());                        // waits for the device
println(dev.backend() == Backend.Cpu);
// Output:
// [12.0, 24.0, 36.0]
// true
```

Guide: [19 — GPU programming](https://github.com/tsootr/book/blob/main/19-gpu-programming.md).

## Devices

| Signature | Description |
|---|---|
| `gpu.devices() -> List<Device> with Gpu` | every usable device, best first; empty without a GPU |
| `gpu.best() -> Device fails GpuError with Gpu` | the first device, or the one chosen with `TSOOTR_GPU`; fails with `NoDevice` |
| `gpu.best_with(features: List<Feature>) -> Device fails GpuError with Gpu` | the best device that has every listed feature; fails with `Unsupported` |

`TSOOTR_GPU` chooses by backend and index: `TSOOTR_GPU=vulkan:1`, `cuda:0`, `ascend:0`, `cpu`. When a GPU is reachable through two backends (an NVIDIA GPU through CUDA and through Vulkan), it is listed once, under the vendor's own backend.

| `Device` method | Description |
|---|---|
| `fn name(self) -> Str` | `"NVIDIA GeForce RTX 4090"`, `"Apple M3 Max"` |
| `fn vendor(self) -> Vendor` | `Nvidia`, `Amd`, `Apple`, `Intel`, `Qualcomm`, `Arm`, `Huawei`, `MooreThreads`, `Hygon`, `MetaX`, `Biren`, `Cambricon`, `Other(Str)` |
| `fn backend(self) -> Backend` | `Cuda`, `Hip`, `Metal`, `Vulkan`, `WebGpu`, `Ascend`, `Cpu` |
| `fn memory(self) -> Int` | device memory in bytes; on a GPU that shares memory with the CPU, what it may use |
| `fn subgroup_sizes(self) -> List<Int>` | the subgroup sizes the device can run ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#how-a-gpu-runs-code)) |
| `fn has(self, f: Feature) -> Bool` | whether the device supports `f` (below) |
| `fn queue(self) -> Queue` | a new queue; every queue of a device shares its memory |

```tsootr fragment
// declared in std/gpu
enum Feature {
    Threads,        // runs thread kernels (`@kernel`); every GPU, but not NPUs. Tile kernels run everywhere
    F16,            // Float16 arithmetic
    BF16,           // BFloat16 arithmetic
    Fp8,            // 8-bit float arithmetic
    Int8Dot,        // dot products of 8-bit integers
    MatrixUnits,    // matrix tiles run on matrix units, not as ordinary arithmetic
    Atomics64,      // 64-bit atomics
    UnifiedMemory,  // CPU and GPU share memory: uploads and downloads don't copy
}
```

## Buffers

A buffer is an array in GPU memory. Its elements are `Plain` values: numbers, `Bool`, arrays and `@derive(Plain)` structs ([05](https://github.com/tsootr/book/blob/main/05-structs-and-enums.md)).

| Signature | Description |
|---|---|
| `fn alloc<T>(self, len: Int) -> Buffer<T> fails GpuError` | on `Device`: `len` elements set to zero; fails with `OutOfMemory` |
| `fn upload<T>(self, data: List<T>) -> Buffer<T> fails GpuError` | on `Device`: a buffer holding a copy of `data`; also from `[T; N]` and, for `Byte`, `Bytes` |
| `fn upload_file(self, path: Path, range: Range<Int>) -> Buffer<Byte> fails GpuError, FsError with Fs` | on `Device`: reads part of a file straight into a buffer, in pieces, without holding it all in CPU memory: model weights |
| `fn len(self) -> Int` | the number of elements |
| `fn download(self) -> List<T> fails GpuError` | waits for every queued operation that writes the buffer, then copies it to the CPU |
| `fn download_range(self, r: Range<Int>) -> List<T> fails GpuError` | part of it |
| `fn write(mut self, at: Int, data: List<T>) -> () fails GpuError` | queues a copy from the CPU into part of the buffer |
| `fn copy_from(mut self, src: Buffer<T>) -> ()` | queues a copy between buffers of the same device |
| `fn view<U>(self) -> Buffer<U>` | the same bytes seen as another `Plain` type (a byte buffer of weights seen as blocks of quantized values); `U` is a number type or a `@repr(C)` or `@repr(packed)` struct, so the bytes mean the same on every device ([05](https://github.com/tsootr/book/blob/main/05-structs-and-enums.md#memory-layout)). Panics if the sizes don't divide |
| `fn freeze(own self) -> ReadBuffer<T>` | makes it read-only and shareable |

- `Buffer<T>` has one owner. It is freed when dropped, after any queued work that uses it.
- `ReadBuffer<T>` is read-only. `.copy()` is cheap: copies share the same GPU memory, and it is freed when the last copy is dropped. It is `Send`, so model weights uploaded once can be used by every request task. Kernels take it wherever they take a read `Buffer<T>`.
- On a device with `UnifiedMemory`, `upload` and `download` share memory with the CPU instead of copying when the data allows it.

## Queues and launches

A queue runs operations in the order they were added. Adding an operation doesn't wait.

| Signature | Description |
|---|---|
| `fn launch(self, k: Launch, grid: Grid) -> ()` | queues a kernel launch; `k` comes from calling a `@kernel` or `@tile_kernel` function ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#kernels)). A thread kernel on a device without `Threads` fails at the next wait with `Unsupported` |
| `fn finish(self) -> () fails GpuError` | waits until everything queued so far is done; fails if a kernel panicked or the device was lost |
| `fn record(self, f: fn(Queue) -> ()) -> Graph fails GpuError` | records the launches and copies that `f` queues, without running them |
| `fn replay(self, g: Graph) -> ()` | queues a recorded sequence again |

**Waiting doesn't block the server.** `finish` and `download` park the current task until the GPU is done ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md)); the worker thread runs other tasks meanwhile. Cancelling a task that waits stops the wait; work already queued on the GPU still completes, and its buffers are freed afterwards.

**Ordering between queues.** Operations on different queues of a device may run at the same time. When two queues use the same buffer, the runtime makes the later operation wait for the earlier one, so queues never race on a buffer.

**Recorded sequences.** Generating text runs the same few dozen kernels for every token. Sending each launch separately costs CPU time between kernels; a `Graph` sends the whole sequence at once:

```tsootr fragment
// the decoding loop of a language model; `model`, `hidden` and the kernels come from the application
val step = try q.record(fn(rec) {
    for layer in model.layers {
        rec.launch(rms_norm(hidden, layer.norm, &normed), grid: rows);
        // … the other kernels of one decoding step
    }
});
for _ in 0..max_tokens {
    q.replay(step);
    val token = try next_token.download();
    // append the token, stop at the end-of-text token
}
```

A graph keeps the buffers it uses alive. Changing which buffers a step uses means recording a new graph; changing their contents (the next token, the KV cache) doesn't.

### `Grid`

| Signature | Description |
|---|---|
| `Grid.threads(n: Int, group: Int = 256) -> Grid` | at least `n` threads in groups of `group`; the last group may contain extra threads, so kernels test `i < len` |
| `Grid.threads2(w: Int, h: Int, group: (Int, Int) = (16, 16)) -> Grid` | a 2D grid; also `threads3` |
| `Grid.groups(n: Int, group: Int) -> Grid` | exactly `n` groups |
| `Grid.programs(n0: Int, n1: Int = 1, n2: Int = 1) -> Grid` | for tile kernels: `n0 × n1 × n2` programs ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#tile-kernels)) |
| `fn subgroup(own self, size: Int) -> Grid` | asks for a subgroup size; the launch fails with `Unsupported` if the device can't run it |

## Implementations

| Implementation | Use |
|---|---|
| `SystemGpu` | the GPUs and NPUs of the machine, through CUDA (NVIDIA), HIP (AMD), Metal (Apple), Vulkan (every vendor with a Vulkan driver), the Ascend runtime of CANN (Huawei) or WebGPU (in a browser). The default in `main` |
| `CpuGpu` | runs kernels on the CPU; for tests, and as a slow fallback |
| `NoGpu` | no device: `gpu.best()` fails with `NoDevice` |

| Signature | Description |
|---|---|
| `CpuGpu.new(subgroup: Int = 32, memory: Int = 1_073_741_824) -> CpuGpu` | a CPU device with the given subgroup size and memory limit. Every bounds check, race check and barrier check is active; threads run in a fixed order, so results are reproducible |
| `CpuGpu.npu(cores: Int = 8) -> CpuGpu` | a CPU device that behaves like an NPU: it runs tile kernels one program per core, and has no `Threads` feature, so a thread kernel fails with `Unsupported`. Tests code meant for Ascend without one |
| `SystemGpu.with_fallback() -> SystemGpu` | like `SystemGpu`, but lists a `CpuGpu` device last, so a program also runs, slowly, on a machine without a GPU |

The drivers are part of the operating system or the vendor's driver package, loaded when the program starts. `SystemGpu` is written in Tsootr, in the standard library's system layer, which calls each driver's functions directly ([system layer](https://github.com/tsootr/reference/blob/main/system-layer.md#per-platform)); no C binding library is involved. Building needs no vendor toolkit, and a program with GPU targets starts on any machine. On Ascend, kernels are finished by the compiler of the installed CANN software the first time they are loaded, and cached in the cache directory ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#targets)).

## Observability

- `TSOOTR_TRACE=gpu` prints each launch, copy and wait with its duration.
- The `Metrics` capability receives `gpu_memory_used_bytes`, `gpu_kernel_seconds` (a histogram per kernel) and `gpu_queue_wait_seconds` ([metrics](metrics.md)).
- `tsootr gpu info` lists the devices, backends, features and drivers the program would see ([CLI](https://github.com/tsootr/lang/blob/main/docs/reference/tool.md)).

## Errors

```tsootr fragment
// declared in std/gpu
@derive(Error, Debug)
enum GpuError {
    @{ msg: "no GPU device found" }                                     NoDevice,
    @{ msg: "out of GPU memory: {wanted} bytes requested" }             OutOfMemory(wanted: Int),
    @{ msg: "{feature} is not supported by {device}" }                  Unsupported(feature: Str, device: Str),
    @{ msg: "kernel {kernel} panicked in thread {thread}: {reason}" }   KernelPanicked(kernel: Str, thread: Int, reason: Str),
    @{ msg: "GPU device lost: {reason}" }                               DeviceLost(reason: Str),
}
```

`DeviceLost` means the driver reset the GPU (a crash in another program, a driver update, a GPU removed): every buffer of that device is gone, and the program must upload its data again, usually to a device from a new `gpu.best()`.

## Testing

```tsootr
test "scale_add computes a·x + y" {
    using Gpu = CpuGpu.new(subgroup: 16) {
        val dev = try gpu.best();
        val x = try dev.upload([1.0, 2.0]);
        val y = try dev.upload([0.5, 0.5]);
        mut out = try dev.alloc<Float32>(2);
        dev.queue().launch(scale_add(3.0, x, y, &out), grid: Grid.threads(2, group: 16));
        expect_eq(try out.download(), [3.5, 6.5]);
    }
}
```

`tsootr test --gpu=all` runs every test that provides `CpuGpu` again on each real backend of the machine, and `--gpu=cpu` (the default) only on the CPU. Compare floating-point results with `expect_approx`, or `expect_close` for tensors ([gpu/ops](gpu-ops.md#testing)), since GPUs may add numbers in another order.

## See also

- [19 — GPU programming](https://github.com/tsootr/book/blob/main/19-gpu-programming.md): the execution model, kernel rules and safety.
- [gpu/ops](gpu-ops.md): tensors and the operations of LLM inference.
- [simd](simd.md): vector instructions on the CPU.

## Design rationale

- **The GPU is a capability.** Code that uses a device says `with Gpu`, and tests provide `CpuGpu`, which runs the same kernels on the CPU with bounds, race and barrier checks, so GPU code is tested on any machine.
- **One program for every vendor.** Kernels compile for each backend from the same source, and the drivers are called directly from the standard library: no vendor toolkit is needed to build, and the program starts on machines with any GPU, or none.
- **Waiting suspends the task, not the thread.** A server that runs inference keeps serving other requests while the GPU works.
- **Buffers have owners.** A `Buffer` is freed when its owner drops it, after the queued work that uses it, so a buffer can't be freed while a kernel still reads it.
