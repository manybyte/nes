# Clipped metasprite measurements

## Implementation

Both optional assembly paths use one record loop. The physical specialization
removes bounds comparisons implied by PPU coordinate encoding. The bounded
specialization accepts copied writable origin limits. Both subtract 128
from the signed X origin and 129 from physical Y once. The transformed offset
(delta XOR $80) is added normally. A biased high byte of zero or $FF can
yield a representable origin, and carry identifies the valid case. Other high
bytes reject the entire draw immediately. X is tested first, the OAM cursor
stays in X across accepted records, and one hardware-stack byte holds the
candidate X until Y also passes. A page advance handles skipped lists longer
than 64 records.

The alternative setup-time offset range classifier cost 187 CODE bytes and
was slower for typical small frames. Initial direct generic kernel
measurements (kernel including RTS, excluding caller input writes and JSR)
for 1, 2, 4, 8, 16 interior parts at physical (128,128) were 199, 338, 616,
1172, 2284 cycles and 138 CODE bytes. The offset-range prototype took 372,
474, 678, 1086, 1902 cycles. The optimized biased physical kernel took 183,
291, 507, 939, 1803 cycles at 138 bytes. Its generic variant took 211, 339,
595, 1107, 2131 cycles at 164 bytes. Most actors in the integration workload
have two parts, favoring biased setup.

## Linked CODE and RAM

Sizes from the NROM fixture linker map cover the individual optional archive
objects, excluding the existing OAM cursor, full flag and DMA hook.

| Optional object | CODE bytes | Extra zero page bytes |
|---|---:|---:|
| Physical direct | 138 | 6 shared |
| Bounded direct | 164 | 6 shared + 4 bounds |
| C physical adapter | 35 | 0 |
| C bounded adapter | 54 | 0 |

C arguments occupy 4 or 6 bytes on the software stack and use the existing
cc65 increment helpers. The direct assembly route requires no C adapter or
software stack. Its measured hardware stack peak is 3 bytes from the call
site (2 for JSR, 1 candidate coordinate). The optimized C call fixture peaks
at 5 bytes including its caller and the adapter. Upstream unoptimized C
peaks at 7. The optional workspace is exclusively mainline scratch. There
is no additional BSS, per-actor allocation, OAM page or vblank work.
The complete NROM image is 40,976 bytes, including mapper padding and CHR.

## Measured call costs

`tests/bench_oam_clip.py` uses retro65 sim65, revision a6530f469, CPU 2A03.
Each direct sample has its input words and optional bounds already in zero
page. Each C sample measures from a call to the compiled C function through
argument setup, adapter, kernel and stack cleanup. Linked CODE size excludes
the harness and includes the relevant C caller and any linked ABI helpers.
Upstream cc65 V2.19 (checkout reports N/A revision) is compiled with no
optional optimization flags. Both C producers link to the same assembly
library and retro65 sim6502 runtime. The retro65 unoptimized caller matched
the upstream unoptimized caller on these inputs. All 287 samples passed
an exact 256-byte OAM comparison, cursor/full check and restoration of both
stack pointers. Hardware stack depth uses a stack canary.

The complete measured matrix is in
[oam-clipping-cycles.csv](oam-clipping-cycles.csv).

| Workload / input | CPU | retro65 mode / goal / configuration | cc65 unopt linked CODE bytes | retro65 linked CODE bytes before → after (change) | Δ bytes vs cc65 | cc65 unopt call cycles | retro65 call cycles before → after (change) | Δ cycles vs cc65 | Check |
|---|---|---|---:|---:|---:|---:|---:|---:|---|
| C-legacy, 1 parts | 2A03 | unopt → -Oirs | 142 | 142 → 132 (-10 (-7.0%)) | -10 (-7.0%) | 242 | 242 → 211 (-31 (-12.8%)) | -31 (-12.8%) | PASS |
| C-legacy, 2 parts | 2A03 | unopt → -Oirs | 142 | 142 → 132 (-10 (-7.0%)) | -10 (-7.0%) | 316 | 316 → 285 (-31 (-9.8%)) | -31 (-9.8%) | PASS |
| C-legacy, 4 parts | 2A03 | unopt → -Oirs | 142 | 142 → 132 (-10 (-7.0%)) | -10 (-7.0%) | 464 | 464 → 433 (-31 (-6.7%)) | -31 (-6.7%) | PASS |
| C-legacy, 8 parts | 2A03 | unopt → -Oirs | 142 | 142 → 132 (-10 (-7.0%)) | -10 (-7.0%) | 760 | 760 → 729 (-31 (-4.1%)) | -31 (-4.1%) | PASS |
| C-legacy, 16 parts | 2A03 | unopt → -Oirs | 142 | 142 → 132 (-10 (-7.0%)) | -10 (-7.0%) | 1352 | 1352 → 1321 (-31 (-2.3%)) | -31 (-2.3%) | PASS |
| C-physical, 1 parts | 2A03 | unopt → -Oirs | 240 | 240 → 237 (-3 (-1.2%)) | -3 (-1.2%) | 414 | 414 → 362 (-52 (-12.6%)) | -52 (-12.6%) | PASS |
| C-physical, 2 parts | 2A03 | unopt → -Oirs | 240 | 240 → 237 (-3 (-1.2%)) | -3 (-1.2%) | 526 | 526 → 473 (-53 (-10.1%)) | -53 (-10.1%) | PASS |
| C-physical, 4 parts | 2A03 | unopt → -Oirs | 240 | 240 → 237 (-3 (-1.2%)) | -3 (-1.2%) | 750 | 750 → 695 (-55 (-7.3%)) | -55 (-7.3%) | PASS |
| C-physical, 8 parts | 2A03 | unopt → -Oirs | 240 | 240 → 237 (-3 (-1.2%)) | -3 (-1.2%) | 1198 | 1198 → 1139 (-59 (-4.9%)) | -59 (-4.9%) | PASS |
| C-physical, 16 parts | 2A03 | unopt → -Oirs | 240 | 240 → 237 (-3 (-1.2%)) | -3 (-1.2%) | 2094 | 2094 → 2027 (-67 (-3.2%)) | -67 (-3.2%) | PASS |
| C-bounds, 1 parts | 2A03 | unopt → -Oirs | 292 | 292 → 293 (+1 (+0.3%)) | +1 (+0.3%) | 576 | 576 → 491 (-85 (-14.8%)) | -85 (-14.8%) | PASS |
| C-bounds, 2 parts | 2A03 | unopt → -Oirs | 292 | 292 → 293 (+1 (+0.3%)) | +1 (+0.3%) | 707 | 707 → 622 (-85 (-12.0%)) | -85 (-12.0%) | PASS |
| C-bounds, 4 parts | 2A03 | unopt → -Oirs | 292 | 292 → 293 (+1 (+0.3%)) | +1 (+0.3%) | 969 | 969 → 884 (-85 (-8.8%)) | -85 (-8.8%) | PASS |
| C-bounds, 8 parts | 2A03 | unopt → -Oirs | 292 | 292 → 293 (+1 (+0.3%)) | +1 (+0.3%) | 1493 | 1493 → 1408 (-85 (-5.7%)) | -85 (-5.7%) | PASS |
| C-bounds, 16 parts | 2A03 | unopt → -Oirs | 292 | 292 → 293 (+1 (+0.3%)) | +1 (+0.3%) | 2541 | 2541 → 2456 (-85 (-3.3%)) | -85 (-3.3%) | PASS |

Direct assembly samples use the same record inputs with a six-cycle JSR.
There is no upstream C equivalent for the assembly-only entry.

| Workload, part count | Physical call cycles | Bounded call cycles | Check |
|---|---:|---:|---|
| inside, 1 | 196 | 224 | PASS |
| inside, 2 | 307 | 355 | PASS |
| inside, 4 | 529 | 617 | PASS |
| inside, 8 | 973 | 1141 | PASS |
| inside, 16 | 1861 | 2189 | PASS |
| left, 1 | 125 | 132 | PASS |
| left, 2 | 236 | 263 | PASS |
| left, 4 | 458 | 525 | PASS |
| left, 8 | 902 | 1049 | PASS |
| left, 16 | 1790 | 2097 | PASS |
| right, 1 | 191 | 219 | PASS |
| right, 2 | 232 | 259 | PASS |
| right, 4 | 314 | 339 | PASS |
| right, 8 | 478 | 499 | PASS |
| right, 16 | 806 | 819 | PASS |
| bottom, 1 | 192 | 219 | PASS |
| bottom, 2 | 269 | 315 | PASS |
| bottom, 4 | 419 | 495 | PASS |
| bottom, 8 | 711 | 831 | PASS |
| bottom, 16 | 1295 | 1503 | PASS |
| hidden, 1 | 43 | 43 | PASS |
| hidden, 2 | 43 | 43 | PASS |
| hidden, 4 | 43 | 43 | PASS |
| hidden, 8 | 43 | 43 | PASS |
| hidden, 16 | 43 | 43 | PASS |
| hidden-y, 1 | 67 | 67 | PASS |
| hidden-y, 2 | 67 | 67 | PASS |
| hidden-y, 4 | 67 | 67 | PASS |
| hidden-y, 8 | 67 | 67 | PASS |
| hidden-y, 16 | 67 | 67 | PASS |
| corner, 2 | 236 | 263 | PASS |
| page-wrap, 71 | 3015 | 2983 | PASS |
| capacity, 66 | 7116 | 8424 | PASS |
| already-full, 4 | 17 | 17 | PASS |

Inside uses origin (96,100), sequential 8-pixel dx offsets and dy=0.
Left uses (-8,100), right (248,100). Bottom uses (96,235) and sequential
8-pixel dy offsets. Hidden and hidden-Y use (-200,100) and (96,-200).
Corner uses (-8,-7) and records at (0,0), (8,8). Page-wrap has 70
unrepresentable X records followed by a visible record. Capacity starts
at cursor 4 with 66 records (63 can enter OAM). Already-full begins with
the full flag set. Both bounded benchmarks use full-physical origin
limits to make their output directly comparable.

Typical accepted physical records add about 111 cycles each in these
fixtures. Generic bounds add about 131. The horizontally rejected record
path adds 41 cycles with the initial valid X bias. Peak measured direct
calls are 7116/8424 cycles for physical/bounded capacity. In that capacity
case the C optimized calls take 7357/8782 cycles. Full calls return in
17 direct cycles or 127/147 optimized C cycles.

## Regression and reproducibility

From the library root:

```sh
make -j8
PATH="$PWD/../retro65/bin:$PATH" make check NES_LIB=../retro65/lib/nes.lib
python3 tests/bench_oam_clip.py ../retro65 ../retro65-compilers/cc65up/bin/cc65
node tests/test_oam_clip_studio.cjs ../studio/app/static/wasm build/check/oam-clipped.nes build/check/oam-clipped.lbl
node tests/test_oam_clip_ares.mjs ../ares/build_wasm_cube_chr/wasm/ares-fc.mjs build/check/oam-clipped.nes build/check/oam-clipped.lbl
```

The NROM fixture validates both C interfaces, direct ca65 entry, all four
edges and signed extremes, long lists, capacity with/without a reserved
sprite-zero slot, 8×8/8×16, caller bounds, legacy wrapping and fast sprites.
Studio validates the entire 256×240 rendered frame in all four combinations
of size and left masking (245,760 pixels), plus each hardware OAM slot.
Ares verifies cartridge logic and published OAM in all four modes. The stock
FCEUX headless runner could not start its OpenGL context on this host.
The optional symbols are checked absent on every profile without clipping.
A separately linked legacy wrapping/fast consumer produced the identical
NROM image with the old and new archives (SHA-256
`fb0aca7634540690f8f364f5478d1d2406221a4a7a59c12c4731f4a417eb31a2`).
