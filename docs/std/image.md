# Images: `std/image`

Reading, transforming and writing images: checking uploads, making thumbnails and responsive sizes, fixing the orientation of phone photos, removing private metadata, and converting to modern formats such as WebP and AVIF.

```tsootr
import std/image;
import std/image.{Image, Fit, Output, Color};
```

No capability is needed: the module works on `Bytes` and never touches files or the network. Read and write files with [fs](fs.md), and send images with `Response.bytes` ([http](http.md#response)).

Image decoders take complex, untrusted input, and in many languages they are a common source of security holes. The decoders here are written in Tsootr, so a malformed file can produce an error but never memory corruption, and size limits stop files built to exhaust memory.

```tsootr
fn thumbnail(upload: Bytes) -> Bytes fails ImageError {
    val img = try image.decode(upload);           // format detected from the content; limits applied
    img.auto_orient()                             // phone photos are often stored sideways
        .resize(.Cover(400, 400))                 // fill a 400×400 square, cropping the excess
        .encode(.WebP(quality: 80))               // location and camera data are removed by default
}

val photo = Image.new(1200, 800, Color.WHITE).encode(.Jpeg());   // stands for an upload
val info = try image.probe(try thumbnail(photo));
println("{info.width}×{info.height}");
// Output: 400×400
```

Guide: [14 — Building a web service](https://github.com/tsootr/book/blob/main/14-building-a-web-service.md) for uploads; [examples/image/uploads.tsr](https://github.com/tsootr/examples/blob/main/image/uploads.tsr) is a complete upload handler.

This module covers what web services need. It is not a graphics editor: drawing, text rendering, SVG and layers are left to packages.

## Probing and metadata

Reading the header is fast and doesn't decode any pixels. Use it to check an upload before doing any real work.

| Signature | Description |
|---|---|
| `image.probe(b: Bytes) -> Info fails ImageError` | the format and dimensions, from the header only |
| `image.metadata(b: Bytes) -> Metadata fails ImageError` | camera metadata (EXIF), without decoding pixels |

```tsootr fragment
// declared in std/image
struct Info {
    format: Format,              // .Jpeg, .Png, .WebP, .Gif, .Avif, .Tiff, .Bmp
    width: Int,
    height: Int,
    has_alpha: Bool,             // has transparency
    frames: Int,                 // 1, or more for an animation
    orientation: Orientation,    // how the camera says the picture must be rotated
}

struct Metadata {
    orientation: Orientation,
    taken_at: Option<DateTime>,
    camera: Option<Str>,
    gps: Option<GeoPoint>,       // latitude and longitude: often a person's home
    icc_profile: Option<Bytes>,  // the colour profile
    exif: Map<Str, Str>,         // every other EXIF field, by name
}
```

## Decoding

| Signature | Description |
|---|---|
| `image.decode(b: Bytes, limits: Limits = Limits {}) -> Image fails ImageError` | the first frame |
| `image.decode_reader(mut r: Reader, limits: Limits = Limits {}) -> Image fails ImageError, IoError` | from a stream |
| `image.decode_animation(b: Bytes, limits: Limits = Limits {}) -> Animation fails ImageError` | every frame ([below](#animation)) |

The format is always detected from the content, never from a file name or a `Content-Type` header, which the sender controls.

| `Limits` field | Default | Purpose |
|---|---|---|
| `max_pixels` | `50_000_000` | width × height; a tiny file can claim to be 100,000 × 100,000 pixels |
| `max_bytes` | `50_000_000` | input size |
| `max_frames` | `1_000` | for animations |

Limits are checked from the header, before any memory is allocated for pixels.

## Formats

| Format | Decode | Encode |
|---|---|---|
| JPEG | yes | yes |
| PNG | yes | yes |
| WebP | yes | yes (lossy and lossless) |
| GIF | yes | yes |
| AVIF | yes | with the `image-avif` feature, because the encoder is slow to compile and large |
| TIFF, BMP | yes | no |

Two common formats are deliberately absent:
- **HEIC/HEIF** is not supported because of patent licensing. Phones can export JPEG instead, and browsers upload HEIC rarely.
- **SVG** is not an image format but a document that can contain scripts and links to other files. Treat uploaded SVG files as untrusted HTML, or reject them.

To enable AVIF encoding, add `std_features = ["image-avif"]` to the `[build]` table of `tsootr.toml` ([10](https://github.com/tsootr/book/blob/main/10-modules-and-packages.md#packages)).

## `Image`

An `Image` is a value: every operation returns a new image and leaves the original unchanged, so one decoded image can produce several sizes.

| Signature | Description |
|---|---|
| `Image.new(width: Int, height: Int, fill: Color) -> Image` | an image of one colour |
| `Image.from_rgba(width: Int, height: Int, pixels: Bytes) -> Image fails ImageError` | 4 bytes per pixel, row by row |
| `fn width(self) -> Int`, `fn height(self) -> Int` | the size in pixels |
| `fn source_format(self) -> Option<Format>` | the format it was decoded from |
| `fn resize(self, fit: Fit, filter: Filter = .Lanczos3, upscale: Bool = false) -> Image` | [below](#resizing) |
| `fn crop(self, x: Int, y: Int, width: Int, height: Int) -> Image` | clamped to the image |
| `fn rotate(self, r: Rotation) -> Image` | `.Quarter` (90° clockwise), `.Half`, `.ThreeQuarters`: exact, no quality loss |
| `fn rotate_degrees(self, angle: Float, background: Color) -> Image` | any angle; the corners are filled with `background` |
| `fn flip_horizontal(self) -> Image`, `fn flip_vertical(self) -> Image` | a mirror image, left to right or top to bottom |
| `fn auto_orient(self) -> Image` | applies the orientation recorded by the camera, then resets it |
| `fn grayscale(self) -> Image` | the same image in shades of grey |
| `fn blur(self, radius: Float) -> Image`, `fn sharpen(self, amount: Float) -> Image` | a Gaussian blur with this radius in pixels; an unsharp mask of this strength |
| `fn adjust(self, brightness: Float = 0.0, contrast: Float = 0.0) -> Image` | each from `-1.0` to `1.0` |
| `fn overlay(self, top: Image, x: Int, y: Int, opacity: Float = 1.0) -> Image` | draws `top` over this image: watermarks, badges |
| `fn pixel(self, x: Int, y: Int) -> Option<Color>` | `none` outside the image |
| `fn to_rgba(self) -> Bytes` | the raw pixels, 4 bytes each (red, green, blue, alpha), row by row from the top left |
| `fn encode(self, o: Output, metadata: Keep = .ColorProfile) -> Bytes` | [below](#encoding) |

`Image` implements `Eq` (same size and pixels) and `Debug` (format and size, not the pixels).

## Resizing

```tsootr fragment
// declared in std/image
variant Fit {
    Exact(width: Int, height: Int),                              // stretched to exactly this size
    Contain(width: Int, height: Int),                            // fits inside, keeping its proportions
    Cover(width: Int, height: Int, gravity: Gravity = .Center),  // fills the box, the excess is cropped
    Width(width: Int),                                           // this width, height in proportion
    Height(height: Int),
}
```

`Gravity` chooses which part `Cover` keeps: `.Center`, `.Top`, `.Bottom`, `.Left`, `.Right`. With `upscale: false` (the default), an image already smaller than the target is returned at its own size, never blown up and blurred.

`Filter` trades quality for speed: `.Lanczos3` (sharpest, default), `.Bilinear`, `.Nearest` (pixel art, fastest).

```tsootr
val upload = Image.new(2000, 1000, Color.BLACK).encode(.Png());
val img = try image.decode(upload);
val sizes = [320, 640, 1280].map(fn(w) => img.resize(.Width(w)).encode(.WebP()));
println(sizes.len());
println([320, 640, 1280].map(fn(w) => img.resize(.Width(w)).height()));   // proportions kept
// Output:
// 3
// [160, 320, 640]
```

## Encoding

```tsootr fragment
// declared in std/image
variant Output {
    Jpeg(quality: Int = 85, progressive: Bool = true),
    Png(compression: Int = 6),                         // 0 (fastest) to 9 (smallest); always lossless
    WebP(quality: Int = 80, lossless: Bool = false),
    Avif(quality: Int = 60),                           // with the `image-avif` feature
    Gif,
}
```

| Signature | Description |
|---|---|
| `fn mime(self) -> Str` | on `Output`: `"image/webp"`, … for the `Content-Type` header |
| `fn extension(self) -> Str` | `"webp"`, … |

**Metadata is removed by default.** Photos from phones often carry the GPS position where they were taken, and serving them as uploaded can reveal where a user lives. `metadata` controls what is kept:

| `Keep` | Kept |
|---|---|
| `.None` | nothing |
| `.ColorProfile` (default) | only the colour profile, so colours look the same |
| `.All` | everything, including location: only for images you produced yourself |

Encoding a format without transparency (JPEG) from an image with transparency places it on white; call `overlay` on a background image first for another colour.

## Animation

`image.decode` returns the first frame of an animated GIF or WebP, which is what a thumbnail needs. To keep the animation:

| Signature | Description |
|---|---|
| `image.decode_animation(b: Bytes, limits: Limits = Limits {}) -> Animation fails ImageError` | every frame of an animated GIF, WebP or AVIF, with its delay |
| `animation.frames: List<Frame>` | each `Frame` has `image: Image` and `delay: Duration` |
| `animation.loops: Option<Int>` | `none` for forever |
| `fn map(self, f: fn(Image) -> Image) -> Animation` | transforms every frame: `anim.map(fn(f) => f.resize(.Width(200)))` |
| `fn encode(self, o: Output) -> Bytes fails ImageError` | `.Gif` or `.WebP(…)`; other formats fail with `Unsupported` |

## `Color`

| Signature | Description |
|---|---|
| `Color.rgb(r: Int, g: Int, b: Int) -> Color` | each 0–255 |
| `Color.rgba(r: Int, g: Int, b: Int, a: Int) -> Color` | from components between 0 and 255; `a` is the opacity |
| `Color.hex(s: Str) -> Option<Color>` | `"#ff8800"`, `"#f80"`, `"#ff880080"` |
| `Color.WHITE`, `Color.BLACK`, `Color.TRANSPARENT` | constants |
| `r`, `g`, `b`, `a` | fields |

## CPU work

Decoding and resizing are CPU-heavy: a 24-megapixel photo takes tens of milliseconds. The runtime pauses long computations regularly so other requests keep being served ([13](https://github.com/tsootr/book/blob/main/13-concurrency.md#blocking-and-cpu-heavy-code)), but many uploads at once can still saturate every core. Limit how many are processed at the same time with a [`Semaphore`](sync.md#semaphore), and spread a batch over all cores with `parallel for`:

```tsootr
fn variants(img: Image, widths: List<Int>) -> List<Bytes> {
    mut out = List<Bytes>.with_len(widths.len());
    parallel for i, w in widths.enumerate() {
        out[i] = img.resize(.Width(w)).encode(.WebP());
    }
    out
}
```

## Errors

```tsootr fragment
// declared in std/image
@derive(Error, Debug)
variant ImageError {
    @{ msg: "not a recognised image format" }
    UnknownFormat,

    @{ msg: "{format} is not supported for this operation" }
    Unsupported(format: Str),

    @{ msg: "corrupt image: {reason}" }
    Corrupt(reason: Str),

    @{ msg: "image is {width}×{height}, more than {max_pixels} pixels" }
    TooLarge(width: Int, height: Int, max_pixels: Int),

    @{ msg: "image exceeds the {limit} limit" }
    LimitExceeded(limit: Str),
}
```

## Testing

- Build test images with `Image.new(…)` and `overlay`, so tests need no files.
- `expect_image_eq(actual, expected, tolerance: 0.01)` compares pixels and, on failure, reports the size difference or the share of pixels that differ ([testing](testing.md#assertions)). A small tolerance absorbs lossy encoding.
- `image.probe(output)` checks the format and size of encoded output cheaply.
- `expect_snapshot(img)` stores the image as PNG next to the test and compares it on later runs.

```tsootr
test "thumbnails are square and never larger than 400" {
    val photo = Image.new(1200, 800, Color.WHITE).encode(.Jpeg());
    val info = expect_ok(image.probe(expect_ok(thumbnail(photo))));
    expect_eq((info.format, info.width, info.height), (.WebP, 400, 400));
}
```

## See also

[fs](fs.md) to read and write files, [http](http.md) for uploads (`req.multipart()`) and `Response.bytes`, [io](io.md) for streams.

## Design rationale

- **Decoders written in Tsootr.** Image decoders parse complex, hostile input; written in a memory-safe language, a malformed file causes an error, never memory corruption. Limits on pixels and frames stop files built to exhaust memory.
- **Private metadata is removed by default.** Phone photos carry the place they were taken; encoding drops location and camera data unless code asks to keep it, so a profile picture doesn't publish someone's address.
- **No capability.** The module works on `Bytes`, so image code is pure, runs in parallel without coordination, and is tested without files.
