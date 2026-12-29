# Tensors and inference operations: `std/gpu/ops`

> **Not frozen.** This module doesn't belong to [the core](https://github.com/tsootr/lang/blob/main/docs/rules/30-versions.md#the-core), and can change with every version.

The operations a language model needs to generate text, ready to use on every GPU and on Huawei Ascend NPUs: matrix products (also with compressed weights), attention with a KV cache, normalisation, position encoding, activations and sampling. Each one is written as a Tsootr [tile kernel](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#tile-kernels), so the same code runs on GPUs and NPUs; it is tuned for each family and checked against a CPU version.

This module is for **running** models (inference). Loading a model file, splitting text into tokens, scheduling many requests and serving an HTTP API are left to packages built on it, as are training and gradients ([what is not here](#what-is-not-here)).

```tsootr
import std/gpu/ops.{Tensor, QTensor, Quant, KvCache, AttentionParams};
import std/gpu/ops;
```

```tsootr
val dev = try gpu.best();                           // a CPU device in doc examples
val q = dev.queue();
val scores = try Tensor.upload<Float32>(dev, [1.0, 2.0, 3.0, 2.0, 2.0, 2.0], shape: [2, 3]);
val probs = try ops.softmax(q, scores);             // each row becomes weights that add up to 1
val best = try ops.argmax(q, scores);
println(probs.shape());
println(try best.download());
val p = try probs.download();
println(Float(p[3] + p[4] + p[5]).approx_eq(1.0, rel: 1e-6));
// Output:
// [2, 3]
// [2, 0]
// true
```

On a tie, `argmax` picks the first position, so the second row gives `0`.

Guide: [19 — GPU programming](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#tile-kernels).

## Tensors

A tensor is a buffer seen as a multi-dimensional array: a matrix of 4096 × 4096 weights, or a batch of 8 sequences of 512 tokens of 4096 numbers each. Its **shape** lists the size of each dimension (`[8, 512, 4096]`), and its **strides** say how far apart consecutive elements of each dimension are in the buffer, so that transposing or slicing a tensor doesn't copy it.

`Tensor<T>` holds elements of `Float32`, `Float16`, `BFloat16`, `Int32`, `Int8`, `F8E4M3` or `F8E5M2`, or of `UInt8`, `UInt16` and `UInt32` for raw data such as quantized weights.

On the CPU, shapes and positions are `List<Int>`. Inside a [tile kernel](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#rules-and-operations), where nothing can allocate, the same tensor has a fixed rank and its shape is an `[Int; R]`.

| Signature | Description |
|---|---|
| `Tensor.zeros<T>(dev: Device, shape: List<Int>) -> Tensor<T> fails GpuError` | a new tensor of this shape, filled with zeros |
| `Tensor.upload<T>(dev: Device, data: List<T>, shape: List<Int>) -> Tensor<T> fails GpuError` | panics if `data` doesn't have exactly the shape's number of elements |
| `Tensor.from_buffer<T>(buf: ReadBuffer<T>, shape: List<Int>) -> Tensor<T>` | for weights uploaded with `upload_file` |
| `fn shape(self) -> List<Int>`, `fn len(self) -> Int` | the size of each dimension; the number of elements |
| `fn reshape(self, shape: List<Int>) -> Tensor<T>` | same elements, another shape; no copy, panics if the counts differ |
| `fn slice(self, dim: Int, r: Range<Int>) -> Tensor<T>` | a part along one dimension; no copy |
| `fn transpose(self, a: Int, b: Int) -> Tensor<T>` | swaps two dimensions; no copy |
| `fn contiguous(self, q: Queue) -> Tensor<T> fails GpuError` | a packed copy, for operations that need one |
| `fn convert<U>(self, q: Queue) -> Tensor<U> fails GpuError` | converts each element; float to integer rounds to nearest and saturates |
| `fn download(self) -> List<T> fails GpuError` | the elements in row-major order |

### Numbers in 8 and 16 bits

Models store numbers with fewer bits than `Float32` to save memory and memory bandwidth, which limits the speed of text generation.

| Type | Bits | Range and precision | Use |
|---|---|---|---|
| `Float16` ([built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#overview)) | 16 | ±65504, about 3 decimal digits | activations, weights |
| `BFloat16` ([built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#overview)) | 16 | the range of `Float32`, about 2 decimal digits | activations, weights |
| `F8E4M3` ([built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#overview)) | 8 | ±448, about 1 decimal digit | weights, KV cache |
| `F8E5M2` ([built-in types](https://github.com/tsootr/lang/blob/main/docs/reference/built-in-types.md#overview)) | 8 | ±57344, less precise | gradients, some KV caches |

`F8E4M3` and `F8E5M2` are storage types: they convert to and from `Float32` (`F8E4M3.from_f32(x)`, `v.to_f32()`), and arithmetic converts them first, except on GPUs with the `Fp8` feature, where matrix products use them directly.

## Compressed weights: `QTensor`

**Quantization** stores weights in 2 to 8 bits each instead of 16. The weights are cut into small blocks (32 to 256 values), and each block stores small integers plus a scale factor: the value is about `scale × integer`. A 4-bit model takes a quarter of the memory of a 16-bit one, and generates text up to four times faster, because generating each token means reading every weight once.

| `Quant` format | Bits per weight | Block |
|---|---|---|
| `Q8_0` | 8.5 | 32 values, one 16-bit scale |
| `Q4_0`, `Q4_1` | 4.5, 5 | 32 values, a scale (and a minimum for `Q4_1`) |
| `Q2_K` … `Q6_K` | about 2.6 to 6.6 | 256 values in sub-blocks, each with its own scale ("k-quants") |
| `Mxfp4` | 4.25 | 32 4-bit floats sharing one 8-bit power-of-two scale |
| `Fp8Block` | 8.25 | `F8E4M3` values with a scale per 128 values |

On Ascend NPUs, the matrix unit multiplies `Float16`, `BFloat16` and `Int8` directly; 4-bit formats and k-quants are expanded block by block on the vector unit just before the multiplication.

The block layouts are byte-for-byte those of the GGUF model file format and of the MX formats of the Open Compute Project, so weights read from a model file are used as they are, without conversion.

| Signature | Description |
|---|---|
| `QTensor.from_buffer(buf: ReadBuffer<Byte>, format: Quant, shape: List<Int>) -> QTensor fails QuantError` | wraps quantized weights; fails if the byte count doesn't match the shape and format |
| `ops.quantize(q: Queue, t: Tensor<Float32>, format: Quant) -> QTensor fails GpuError` | compresses a tensor: for tests and for converting models |
| `fn dequantize(self, q: Queue) -> Tensor<Float32> fails GpuError` | the weights expanded to `Float32`, for checking or for operations without a compressed form |
| `fn shape(self) -> List<Int>`, `fn format(self) -> Quant` | the shape of the weights it stands for; its compression format |
| `fn blocks(self) -> Tensor<UInt8>` | the raw blocks as a byte tensor of shape `[rows, bytes per row]`, for custom kernels: tile kernels unpack them with bit operations ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#rules-and-operations)), thread kernels can see them as `@repr(packed)` block structs ([05](https://github.com/tsootr/book/blob/main/05-structs-and-enums.md#memory-layout)) |

## Operations

Every operation takes the `Queue` to run on and returns at once; the result is ready when the queue reaches it ([gpu](gpu.md#queues-and-launches)). Each one has an `_into` form that writes into an existing tensor instead of allocating one, which recorded sequences (`Graph`) need: `ops.rms_norm_into(q, x, w, eps, &out)`.

A wrong shape (multiplying a 4096-wide matrix by a 4000-long vector) is a bug in the calling code and panics with both shapes in the message. Shapes read from a model file should be checked when the model is loaded.

### Matrix products

| Signature | Description |
|---|---|
| `ops.matmul(q, a: Tensor<T>, b: Tensor<T>) -> Tensor<T> fails GpuError` | `a` is `[…, m, k]`, `b` is `[…, k, n]`; leading dimensions are batches. Accumulates in `Float32` |
| `ops.linear(q, x: Tensor<T>, w: QTensor, bias: Option<Tensor<T>> = none) -> Tensor<T> fails GpuError` | `x × wᵀ (+ bias)`: the layer of a neural network, with compressed weights stored one output per row. `T` is `Float32`, `Float16` or `BFloat16` |
| `ops.linear_f(q, x: Tensor<T>, w: Tensor<T>, bias: …) -> Tensor<T> fails GpuError` | the same with uncompressed weights |

With one token at a time (generating text), `linear` reads the compressed weights and multiplies them without expanding them in memory. With many tokens at once (reading the prompt), it expands blocks into matrix tiles and uses the matrix units.

### Attention

Attention lets each token of a sequence take information from the tokens before it. Generating a token compares its *query* vector with the *key* vectors of every previous token and takes a weighted sum of their *value* vectors. The keys and values of previous tokens are kept on the GPU in a **KV cache**, so they are computed once per token, not once per step.

```tsootr fragment
// declared in std/gpu/ops
struct AttentionParams {
    heads: Int,              // query heads
    kv_heads: Int,           // key/value heads; fewer than `heads` when heads share them
    head_dim: Int,
    scale: Float = 0.0,      // 0.0 means 1 / sqrt(head_dim)
    causal: Bool = true,     // a token only sees the tokens before it
    window: Option<Int> = none,   // only the last `window` tokens (sliding-window attention)
}
```

| Signature | Description |
|---|---|
| `KvCache.new(dev: Device, layers: Int, kv_heads: Int, head_dim: Int, max_tokens: Int, dtype: CacheType = .F16, page: Int = 16) -> KvCache fails GpuError` | memory for keys and values, in pages of `page` tokens. `CacheType` is `.F16`, `.BF16`, `.Fp8` or `.Q8` |
| `fn add_sequence(mut self) -> SeqId fails GpuError` | a new sequence (one conversation); pages are taken as it grows |
| `fn fork(mut self, s: SeqId) -> SeqId fails GpuError` | a sequence that shares the pages of `s` up to now, for several answers to one prompt |
| `fn remove(mut self, s: SeqId) -> ()` | gives its pages back |
| `fn len(self, s: SeqId) -> Int` | tokens stored for the sequence |
| `ops.attention(q, query: Tensor<T>, key: Tensor<T>, value: Tensor<T>, mut cache: KvCache, layer: Int, seqs: List<SeqId>, p: AttentionParams) -> Tensor<T> fails GpuError` | stores the new keys and values of each sequence in the cache, then computes attention over everything cached. The rows of `query` are split evenly between `seqs`, in order: one sequence with all the tokens of its prompt, or several sequences of different lengths with one new token each |

The computation never builds the full matrix of query-key scores: it processes keys in blocks and keeps a running maximum and sum, so memory stays proportional to the sequence length ("flash attention").

### Normalisation, position and activations

| Signature | Description |
|---|---|
| `ops.rms_norm(q, x: Tensor<T>, weight: Tensor<T>, eps: Float = 1e-6) -> Tensor<T> fails GpuError` | divides each row by its root mean square, then multiplies by `weight` |
| `ops.layer_norm(q, x, weight, bias: Option<Tensor<T>>, eps: Float = 1e-5) -> Tensor<T> fails GpuError` | subtracts the mean of each row and divides by its standard deviation |
| `ops.rope(q, x: Tensor<T>, positions: Tensor<Int32>, p: RopeParams) -> Tensor<T> fails GpuError` | rotary position encoding: rotates pairs of values by an angle that depends on the token's position, so attention can tell how far apart tokens are. `RopeParams { dims, base = 10000.0, pairs: .Interleaved \| .Halves, scaling: .None \| .Linear(Float) \| .Yarn(…) }` |
| `ops.softmax(q, x: Tensor<T>, dim: Int = -1) -> Tensor<T> fails GpuError` | turns each row into weights that are positive and add up to 1 |
| `ops.silu(q, x)`, `ops.gelu(q, x)` | activation functions, element by element |
| `ops.swiglu(q, gate: Tensor<T>, up: Tensor<T>) -> Tensor<T> fails GpuError` | `silu(gate) × up` in one pass |
| `ops.add(q, a, b)`, `ops.mul(q, a, b)`, `ops.scale(q, a, s: Float)` | element by element, with broadcasting of size-1 dimensions |
| `ops.embedding(q, table: QTensor, ids: Tensor<Int32>) -> Tensor<Float32> fails GpuError` | the rows of `table` for each token id; also with an uncompressed `Tensor` |

### Choosing the next token

| Signature | Description |
|---|---|
| `ops.argmax(q, logits: Tensor<T>) -> Tensor<Int32> fails GpuError` | the most likely token of each row (greedy decoding) |
| `ops.top_k(q, logits: Tensor<T>, k: Int) -> (Tensor<T>, Tensor<Int32>) fails GpuError` | the `k` largest values of each row, and their positions |
| `ops.sample(q, logits: Tensor<T>, p: SampleParams, seed: Int) -> Tensor<Int32> fails GpuError` | draws a token per row. `SampleParams { temperature = 1.0, top_k = 0, top_p = 1.0, min_p = 0.0, repetition_penalty = 1.0 }`. The same seed gives the same tokens on the same device; take the seed from the `Rand` capability (`rand.int(0..Int.MAX)`, [os](os.md#randomness-rand-capability-rand)) |

Sampling is written as tile kernels too: each program keeps the best candidates of one block of the vocabulary with `tile.topk`, a second pass merges them, sorts the few survivors with `tile.sort` and uses `cumsum` for top-p and `tile.random` for the draw ([19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md#rules-and-operations)). So sampling also runs on NPUs.

## Example: one decoding step

```tsootr fragment
// `Model` (the weights and settings of each layer) comes from a model-loading package
fn decode_step(q: Queue, m: Model, mut cache: KvCache, seq: SeqId, token: Tensor<Int32>, pos: Tensor<Int32>) -> Tensor<Int32> fails GpuError {
    mut h = try ops.embedding(q, m.embed, token);
    for (i, l) in m.layers.enumerate() {
        val x = try ops.rms_norm(q, h, l.attn_norm);
        val qv = try ops.rope(q, try ops.linear(q, x, l.wq), pos, m.rope);
        val kv = try ops.rope(q, try ops.linear(q, x, l.wk), pos, m.rope);
        val vv = try ops.linear(q, x, l.wv);
        val a = try ops.attention(q, qv, kv, vv, &cache, layer: i, seqs: [seq], p: m.attn);
        h = try ops.add(q, h, try ops.linear(q, a, l.wo));
        val y = try ops.rms_norm(q, h, l.ffn_norm);
        val f = try ops.swiglu(q, try ops.linear(q, y, l.w_gate), try ops.linear(q, y, l.w_up));
        h = try ops.add(q, h, try ops.linear(q, f, l.w_down));
    }
    val logits = try ops.linear(q, try ops.rms_norm(q, h, m.final_norm), m.output);
    ops.argmax(q, logits)
}
```

A complete, tested example with a small model is [examples/gpu/rmsnorm.tsr](https://github.com/tsootr/examples/blob/main/gpu/rmsnorm.tsr).

## Speed

- Each operation has several kernel variants (tile sizes, group sizes, with or without matrix units) per backend. The first call on a device measures the candidates for the shapes in use and keeps the fastest (`@tune`, [15](https://github.com/tsootr/book/blob/main/15-metaprogramming.md#attributes)); the choice is saved in the cache directory, so later runs start fast. `TSOOTR_GPU_TUNE=off` uses fixed defaults.
- Operations that are usually chained (`swiglu`, `rope` on the output of `linear`, attention with the cache update) have combined kernels, written by hand like the others, so intermediate results don't go through memory. The compiler doesn't merge separate kernels on its own.
- Recorded sequences (`Graph`) remove the CPU cost between launches; use the `_into` forms inside them.

## What is not here

- **Model files, tokenizers, request scheduling, serving.** These change quickly with new models and are better as packages. The binary formats a model loader needs are covered by [wire](wire.md), [json](json.md) and `upload_file`.
- **Training.** There are no gradients or optimisers. Inference needs only forward operations; training needs every operation to have a backward version and much more memory management. The kernel language is enough to write them, so training libraries can be packages.
- **Several GPUs working on one model.** A device's buffers can be copied to another device, but splitting a model over several GPUs, with the collective operations that needs, is an open question ([design and research](https://github.com/tsootr/bootstrap/blob/main/docs/internals/research/design-and-research.md#known-risks-and-open-questions)).

## Errors

`GpuError` from [gpu](gpu.md#errors), plus:

```tsootr fragment
// declared in std/gpu/ops
@derive(Error, Debug)
enum QuantError {
    @{ msg: "{format:?} weights of shape {shape:?} need {expected} bytes, got {actual}" }
    SizeMismatch(format: Quant, shape: List<Int>, expected: Int, actual: Int),
    @{ msg: "{format:?} needs the last dimension to be a multiple of {block}" }
    BadShape(format: Quant, block: Int),
}
```

## Testing

| Signature | Description |
|---|---|
| `expect_close(actual: Tensor<T>, expected: Tensor<T>, rel: Float = 1e-3, abs: Float = 1e-5) -> ()` | same shape, and every element within tolerance; reports the worst element and its position |
| `ops.cpu.matmul(a: List<Float32>, b: List<Float32>, m: Int, k: Int, n: Int) -> List<Float32>` | plain CPU versions of every operation in `ops.cpu`, to check custom kernels against |

```tsootr
import std/gpu.{CpuGpu};

test "the GPU softmax matches a direct computation" {
    using Gpu = CpuGpu.new() {
        val dev = try gpu.best();
        val x = try Tensor.upload<Float32>(dev, [0.0, 1.0], shape: [1, 2]);
        val e = Float32(1.0.exp());
        val want = try Tensor.upload<Float32>(dev, [1.0 / (1.0 + e), e / (1.0 + e)], shape: [1, 2]);
        expect_close(try ops.softmax(dev.queue(), x), want);
    }
}

test "the CPU reference multiplies matrices" {
    expect_eq(ops.cpu.matmul([1.0, 2.0, 3.0, 4.0], [5.0, 6.0, 7.0, 8.0], m: 2, k: 2, n: 2), [19.0, 22.0, 43.0, 50.0]);
}
```

Results on two GPU families differ slightly, because they add numbers in different orders and use different instructions. Tests compare with a tolerance; the same device and backend give the same results on every run.

## See also

- [gpu](gpu.md) for devices, buffers and queues.
- [19](https://github.com/tsootr/book/blob/main/19-gpu-programming.md) for writing kernels, including tile kernels.
- [simd](simd.md) for vector code on the CPU, and [math](math.md) for scalar functions.
- [22](https://github.com/tsootr/book/blob/main/22-project-text-generation.md) for a service that runs a model with these operations: batching, KV cache limits and streaming.

## Design rationale

- **Inference only.** Running a model needs a small, stable set of forward operations; training needs backward versions of everything and much more memory management. Keeping the module to inference keeps it small enough to tune well on every device.
- **Written as tile kernels.** One source runs on GPUs of every vendor and on NPUs, and each operation is checked against a plain CPU version in `ops.cpu`.
- **Model file formats are not here.** Formats change with each new model family; packages can follow them faster than the standard library can, while the block layouts of compressed weights are fixed and supported directly.
