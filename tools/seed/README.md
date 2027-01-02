# The seed

This compiler is written in Tsootr, so it takes an earlier one to build it: the **seed**. The file [seed](seed) has its tag and the SHA-256 of its archive, and [get.sh](get.sh) downloads and checks it.

```bash
tools/seed/get.sh /tmp/seed
tools/seed/build.sh /tmp/seed   # target/release/tsootr
```

**The rule for the source:** `src` uses only what the seed and the library of the seed have. `std` may use everything new, because the new compiler is built a second time, by itself and with the new library.

## A new seed

When `src` needs something newer:

1. Commit it in `std` and the compiler first, and wait for CI.
2. Pack this commit: `tools/release/pack.sh <compiler> files <tag>`. The same commit always gives the same archive.
3. Publish the archive as a pre-release with the next tag, such as `seed-2`. The installer doesn't see pre-releases.
4. Write the tag and its SHA-256 into [seed](seed), and a row into the table.

## The chain

| Seed | Commit | Built by |
|---|---|---|
| `seed-1` | `d77fe36` | release 0.0.2 with [0.0.2.patch](0.0.2.patch), and also [bootstrap](https://github.com/tsootr/bootstrap), which is written in Rust. Both give the same archive |

To repeat the first row, apply the patch to `src` of that commit and build it with release 0.0.2. That compiler builds the source without the patch. Release 0.0.2 was built by `bootstrap` with the tag `v0.0.2`.
