# nes

NES primitives for cc65 C and ca65 assembly. Use retro65 with a linker that supports
`--remove-dead` and `remove_dead` segments. The native build was tested with
cc65 V2.19 from retro65 revision `a6530f469`, GNU Make, and Python 3.

## Build a cartridge

Put retro65's bin directory on PATH and set RETRO65 to its installation root.
The library build also finds a built retro65 checkout beside this one. `make pak`
builds every archive and packs `nes.pak`.
For example, save this as `game.c` in the checkout.

```c
#include <nes/nmi.h>
#include <nes/oam.h>

int main(void)
{
    oam_clear();
    for (;;) nmi_wait();
}
```

```sh
make -j8
cc65 -Oirs -t nes -I include -o build/game.s game.c
ca65 -t nes -I asminc -o build/game.o build/game.s
make rom PROFILE=nrom OBJECTS=build/game.o NES_LIB="$RETRO65/lib/nes.lib" ROM=build/game.nes
```

For assembly, provide `_main`, use `.forceimport __STARTUP__` and include
`nes/*.inc` as needed. Link the chosen NES library archive before retro65's nes.lib.
When using packaged files without the Makefile, run both steps below.

```sh
ld65 --remove-dead -C cfg/nes-mmc1-512k.cfg -o game.linked game.o \
    lib/nes-mmc1.lib "$RETRO65/lib/nes.lib"
python3 tools/finalize.py game.linked game.nes
```

**Raw ld65 output for mmc1-512k is incomplete.** The finalizer validates the
image size and copies bank 31, including vectors, to reserved bank 15 so both
halves have identical fixed code. It rejects unexpected data in bank 15 and
invalid reset entry points. Studio's fixed-copy step is equivalent for these
profiles. The finalizer accepts already copied images.

## Profiles and banking

| Profile | Mapper | PRG KiB | Switchable CPU window | Default CHR | Default WRAM |
| --- | ---: | ---: | --- | --- | --- |
| nrom-128 | 0 | 16 | fixed, mirrored | 8 KiB ROM | none |
| nrom | 0 | 32 | fixed | 8 KiB ROM | none |
| unrom, unrom-nc | 2 | 128 | 16 KiB at $8000 | 8 KiB RAM | none |
| unrom-256k | 2 | 256 | 16 KiB at $8000 | 8 KiB RAM | none |
| cnrom | 3 | 32 | fixed | 32 KiB ROM | none |
| mmc1, mmc1-512k | 1 | 256, 512 | 16 KiB at $8000 | 8 KiB RAM | 8 KiB |
| mmc2 | 9 | 128 | 8 KiB at $8000 | 128 KiB ROM | none |
| mmc3, mmc3-512k | 4 | 256, 512 | 8 KiB at $8000 and $A000 | 8 KiB RAM | 8 KiB |
| mmc4 | 10 | 256 | 16 KiB at $8000 | 128 KiB ROM | 8 KiB |
| mmc5, mmc5-512k, mmc5-1m | 5 | 256, 512, 1024 | 8 KiB at $8000 and $A000 | 128 KiB ROM | 8 KiB |
| axrom | 7 | 256 | 32 KiB at $8000 | 8 KiB RAM | none |
| m30 | 30 | 512 | 16 KiB at $8000 | 32 KiB RAM | none |
| a53 | 28 | 256 | 16 KiB at $8000 | 32 KiB RAM | none |

The `cnrom` profile uses [mapper 3, submapper 2](https://www.nesdev.org/wiki/INES_Mapper_003).
Put four consecutive 8 KiB banks in CHARS. Call `bank_chr(0)` through
`bank_chr(3)` or load A and call `_bank_chr` in assembly. Each selection
changes both pattern tables. The library starts at bank zero, ignores
out-of-range selections and writes through matching ROM bytes to avoid
bus conflicts. The most recent selection, including one made by an
interrupt hook, persists. Mirroring is wired horizontal or vertical.

On `nrom-128`, link code and data at $C000–$FFFF. The same bytes are also
visible at $8000–$BFFF. PRG0 and CHRDATA share the one bank with code and
any DPCM samples. Select `unrom-nc` only for conflict-free hardware. The archive name drops
the profile suffix. Set link symbols with ld65 `-D`, e.g. `NES_MIRRORING=0`
for horizontal MMC1 startup and reset (default 1, vertical). Use a matching
physical layout when changing PRG size. The header models one WRAM class
(volatile or battery-backed) and either CHR ROM or CHR RAM. Header overrides
must match the physical board. MMC1, MMC3 and MMC5 start with WRAM writes disabled.
Use the mapper APIs to enable $6000–$7FFF and initialize saves explicitly.
MMC1 can address up to four 8 KiB WRAM banks with compatible wiring.

MMC2 keeps the final 24 KiB at $A000-$FFFF fixed. PRG and data banking share
the single 8 KiB window at $8000. Use `bank_chr(0..15)` to select an 8 KiB
graphics pair in both FD/FE latch alternatives. CHR0 through CHR31 hold
physical 4 KiB graphics banks. The raw registers in `nes/mapper_mmc2.h` or
`nes/mapper_mmc2.inc` expose the individual 4 KiB FD and FE choices for
both pattern tables; direct writes invalidate the generic bank shadows.
Mirroring may be horizontal or vertical.

MMC4 keeps the final 16 KiB at $C000-$FFFF fixed. PRG and data banking share
one 16 KiB window at $8000. `bank_chr(0..15)` selects an 8 KiB graphics pair
for both PPU latch alternatives. `nes/mapper_mmc4.h` and `nes/mapper_mmc4.inc`
expose the independent 4 KiB FD and FE registers; direct writes invalidate
related generic bank shadows. The 8 KiB WRAM at $6000 is always mapped and
can be marked battery-backed using `__NES_BATTERY__=1`. `wram_enable(0)` and
`wram_disable()` succeed without changing its mapping.

MMC5 profiles keep the final 16 KiB at $C000-$FFFF for the runtime, vectors
and DPCM. Place graphics in CHR0 through CHR127 (each a physical 8 KiB bank)
or in CHARS using sections that fit within a 64 KiB linker page. Use
`bank_chr` to select an 8 KiB ROM bank. Override NES_CHR_BANKS up to 128
(1 MiB) with matching hardware. Mode 3 provides independent 8 KiB PRG windows;
the default CHR mode is 0. The mirroring API supports horizontal, vertical
and one-screen modes. MMC5 can use NES_WRAM_SHIFT of 0 or 7-11 for 0, 8, 16,
32, 64 or 128 KiB with matching hardware. The WRAM API enables writes;
MMC5 reads remain available when writes are locked. The 16 KiB layout selects
two ETROM chips. Use `nes/mapper_mmc5.h` or `nes/mapper_mmc5.inc` for ExRAM,
extended attributes, separate sprite/background banks, multiplication and
expansion audio registers. Raw writes to mapping registers invalidate the
generic bank shadows. Raster IRQs need a target in 1-239 and rendering enabled;
the library acknowledges the scanline IRQ before the game IRQ hook.

Include `nes/board.h` or `nes/board.inc` to read the optional link-time
descriptor. For example, use `nes_board.flags & BOARD_IRQ` in C or
`lda _nes_board + board_info::flags` in assembly. No descriptor bytes are
linked unless referenced. BOARD_DATA_WINDOW means independent data banking,
BOARD_IRQ means mapper IRQ, BOARD_MIRROR means programmable mirroring,
BOARD_DPCM means fixed sample placement, BOARD_BATTERY reflects header bit 1,
and BOARD_CHR_SWITCH denotes multiple selectable 8 KiB CHR banks. Mapper
headers cover smaller CHR windows. Mapper 30 reserves CHR bank 3 in four-screen mode.

* Bank numbers are zero-based in native window units. `bank_prg` and
  `BANK_PRG_FIXED` both call the mapper backend. Call outside the affected
  window. Use `bank_call`, wrapped calls or assembly `farjsr` for code in a
  switched bank. AxROM needs RAM or its replicated stub to switch banks.
* `bank_data` aliases PRG except on MMC3 and MMC5 ($A000). Fixed NROM and CNROM ignore
  changes and report bank 0. Unsupported CHR and mirroring setters do
  nothing. Use the getters instead of reading raw register shadows.
* Guard the entire mainline scope with `if (bank_can_push(n)) { bank_push(n);
  /* work */ bank_pop(); }`. This checks depth and numeric range only.
  A rejected push does not reserve a matching pop. Pop at depth zero
  does nothing. NROM and CNROM always accept bank 0 as a no-op.
* Place DPCM samples in DPCM at $C000, aligned to 64 bytes with length
  16n+1. AxROM has no fixed DPCM segment. Raw mapper writes invalidate
  shadows. Avoid direct hardware changes while library hooks are active.
* Mapper 30 erase and program require reserved storage, a known writable
  chip, and a source in RAM or fixed ROM. Only banks 0–30 are accepted.
  Writes must fit in a single 4 KiB sector. The entire destination range
  is checked for erased bytes ($FF) before programming the first byte.
  Physical device polling, timeout recovery and persistence need hardware
  validation before relying on these helpers for valuable saves.

### Automatic assembly far calls

Include `nes/bank.inc` and call a routine by its linked label:

```asm
.import EnemyTick
farjsr EnemyTick       ; linker supplies the PRG bank
farjsr 2, EnemyTick    ; explicit form retains its existing behavior
farjmp EnemyTick       ; tail call, with the usual far-call return contract
```

Both forms preserve the original A, X and Y arguments and the callee's
return values. The one-argument form uses retro65's `.BANK(label)` and its
linked CPU address. It works across object files and for forward labels.
Use the supplied mapper linker layouts (including the MMC1 512 KiB
finalizer). Bank numbers use each mapper's native window units.
On MMC3 and MMC5, automatic code calls target the $8000 PRG window or
fixed $C000–$FFFF, and the independent $A000 data window is rejected.
On MMC2, $A000–$FFFF is fixed. AxROM has a switched 32 KiB window.
NROM and CNROM have fixed PRG. AxROM always uses the replicated call
trampoline, including calls to CODE in bank 0. Invalid addresses, bank
numbers, unsupported mappers and mismatched fixed-bank metadata cause
link errors.

For a fixed destination the linker selects the direct JSR or JMP operand,
so the currently mapped bank stays visible. A fixed callee must preserve
any mapping it changes, as with an ordinary near call. Explicit
`farjsr bank, label` still selects the requested bank even for a fixed label.
The automatic form uses the existing 17-byte setup and can retain the
far-call backend even when linking a fixed destination. Use a 3-byte
`jsr` or `jmp` when you already know a routine is fixed. The fixed
selection requires no additional runtime branch. Wrapped C calls and
`bank_call` retain their existing API and semantics.

`farjmp` relies on the existing return frame. Its pending return address
must be in code that remains mapped in the destination bank, or in an
enclosing far-call trampoline that restores the original caller's bank.
An ordinary switched routine that calls another bank and then returns
should use `farjsr target` followed by `rts`.

`make check-far-auto NES_LIB=../retro65/lib/nes.lib` builds and runs actual
mapper ROMs using Studio's shipped NES WASM. Set `STUDIO_NES_WASM` to the
directory containing its `nes.js` and `nes.wasm` if needed. The tests cover
cross-object calls, nested calls and jumps, A/X/Y, restoration of the
caller and independent data banks, NMI hooks with their scratch state,
C wrapped calls, explicit `bank_call`, invalid destinations and omitted
support. All 18 supplied layouts run in the emulator, including
the MMC1 duplicated fixed region (bank 20), MMC3 bank 60, MMC5 banks 60
and 124, and the AxROM replicated interrupt and call stubs. The AxROM C
fixture uses leaf functions that avoid bank-0 software stack helpers
while other banks are mapped. Additional ROMs force IRQs and real NMIs
at five points in MMC1-512 half switching (including during a serial
write) and four points in Mapper 30 one-screen PRG switching. They test
IRQ, ready and lag frames during both entry and return (30 MMC1 and 24
Mapper 30 interleavings), nested far calls from hooks, A/X/Y return
values and physical PRG/CIRAM/CHR-RAM reads. MMC1
synchronizes pending half writes before interrupt consumers. Mapper 30
keeps the independently updated CHR and screen fields through a shared
conflict-safe latch write. The legacy composite shadow tracks the
selected bank, CHR and page.

The measured call sites are 17 bytes each (same switched bytes for both
forms), with 28 cycles of JSR setup or 25 of JMP setup. Both use the
existing three zero-page scratch bytes. These full-call measurements
include a target that returns A, X and Y, or a fixed target that returns
the current PRG bank. Stack depth is additional hardware stack usage.
The return path reuses the existing `ptr4` scratch pair after the target
has returned, saving nine backend bytes and 23 cycles per switched
call. AxROM's eight copies save 72 bytes. C interrupt hooks preserve this
scratch pair as part of their existing scratch save. Assembly interrupt
slots that use cc65 scratch must save and restore it.

The MMC1 pending-half guard uses one optional ZP byte. Mapper 30's
independent fields use two. Compared with the prior fully linked
switched size probes (including initialized DATA), MMC1 grows from
1196 to 1215 ROM bytes and 22 to 23 ZP bytes, while Mapper 30 grows
from 689 to 698 ROM bytes and 17 to 19 ZP bytes. The later CHR vblank
specialization adds 15 ROM bytes and no RAM to Mapper 30's linked banking
backend. Mapper 30's full-call
cost is 265 cycles versus 264 before the fix. MMC1 same-half calls take
351 versus 384 cycles, and crossing from bank 0 to 20 and back takes
703 versus 694 cycles, with stack depth 11 in both cross-half cases.

| Mapper | Switched auto / explicit cycles | Auto fixed cycles | Switched / fixed stack |
|---|---:|---:|---:|
| M30 | 265 / 265 | 44 | 10 / 2 |
| MMC3 (256/512 KiB) | 253 / 253 | 42 | 10 / 2 |
| MMC5 (256/512/1024 KiB) | 215 / 215 | 42 | 10 / 2 |
| NROM (16/32 KiB), CNROM | 40 / 45 (fixed PRG) | 41 | 2 / 2 |
| UxROM (all profiles) | 219 / 219 | 42 | 10 / 2 |
| MMC1 (256/512 KiB, same half) | 351 / 351 | 42 | 10 / 2 |
| MMC1-512 (cross half) | 703 / 703 | — | 11 / — |
| MMC2, MMC4 | 211 / 211 | 42 | 10 / 2 |
| A53 | 315 / 315 | 44 | 11 / 2 |
| AxROM | 225 / 225 | 229 (bank 0) | 10 / 10 |

Linked size probes measure occupied ROM segment bytes including the
37 initialized DATA bytes (before the MMC1-512 finalizer duplicates
its fixed region), excluding headers and padding, plus ZP and BSS.
The unused include produces the same segments as omitting the include.
Automatic and explicit switched probes also have identical linked sizes.

| Mapper | Omitted ROM/ZP/BSS | Explicit = Auto ROM/ZP/BSS | Auto fixed | Plain fixed |
|---|---:|---:|---:|---:|
| M30 | 289/14/0 | 713/19/0 | 716/19/0 | 302/14/0 |
| MMC3 | 346/15/8 | 510/19/8 | 511/19/8 | 357/16/8 |
| MMC5 | 362/14/1 | 503/18/1 | 504/18/1 | 373/15/1 |
| NROM | 282/13/0 | 309/16/0 | 310/16/0 | 293/13/0 |
| CNROM | 290/13/1 | 317/16/1 | 318/16/1 | 301/13/1 |
| UxROM | 289/14/0 | 421/17/0 | 422/17/0 | 300/14/0 |
| UxROM (no conflict) | 289/14/0 | 405/17/0 | 406/17/0 | 300/14/0 |
| MMC1 | 1057/19/0 | 1215/23/0 | 1216/23/0 | 1068/19/0 |
| MMC2, MMC4 | 309/13/1 | 422/17/1 | 423/17/1 | 320/14/1 |
| A53 | 340/14/1 | 608/18/3 | 611/18/3 | 353/15/1 |
| AxROM (bank 0 for fixed probes) | 2099/17/4 | 2123/17/4 | 2119/17/4 | 2105/17/4 |

## Checked CHR windows

Include `nes/chr.h` or `nes/chr.inc` for mapper-selected CHR window
operations. Bank units follow the requested size and the slot is its
index in the pattern table. For example, `chr_map_4k(1, 3)` selects
4 KiB bank 3 at $1000. Constant assembly `chr_map 8, $0000, 1`
validates at link time and uses the original whole-bank selector.
The selected graphics owner must serialize CHR changes. Existing
`bank_chr` and mapper-native access remain available. See
[CHR bank management](docs/chr-banking.md) for legal windows, ownership,
MMC5 mode/role constraints, getter semantics and measured costs.

## Frame and memory ownership

Startup clears CPU RAM, initializes mapper and runtime state, enables NMI
and calls main. Select NES_REGION consistently across objects (default NTSC).
The C ABI is cc65 fastcall. The rightmost byte is in A, a word in A/X
(low/high), preceding arguments on the software stack. Treat A, X, Y and
cc65 temporaries as scratch. The default software stack is 256 bytes,
OAM is $0200–$02FF, and the VRAM queue occupies $0100–$017F. Budget the
remaining hardware stack for nested calls, interrupts and hook saves.

`nmi_wait` publishes a ready frame. Ready frames perform OAM DMA, VRAM queue,
palette, NMI_LIB and NMI_GAME before applying scroll and masks. Lag frames
skip this work. NMI_MAP and NMI_AUDIO still run before restore. The
NMI_GAME_C slot is reached but skips the registered C callback on lag frames.
IRQ_LIB, IRQ_GAME and IRQ_GAME_C run between save and restore. Mapper 30
and A53 frame CHR owners use the optional `IRQ_FRAME_SAVE` and
`IRQ_FRAME_RESTORE` linker slots immediately before regular IRQ bank
save and after regular IRQ bank restore, respectively. Assembly
fragments in these slots and STARTUP_GAME fall through. Preserve interrupted
scratch state and acknowledge IRQ sources. C hook wrappers save 24 cc65
scratch bytes on the hardware stack. Use assembly slots for tight timing.

### Game clocks

Use `<nes/clock.h>` or `nes/clock.inc` on any profile. Each `game_clock`
occupies three caller-owned bytes. Keep it in writable RAM and use it
from the main loop. No clock adds work to NMI. Games that never reference
the clock link no clock code or state.

```c
#include <nes/clock.h>
#include <nes/nmi.h>

static game_clock timer;
static uint16 elapsed;
static uint8 remaining = 90;

int main(void)
{
    uint8 ticks;
    clock_start(&timer, clock_fps());
    for (;;) {
        nmi_wait();
        ticks = clock_poll(&timer);
        elapsed += ticks;
        remaining = ticks >= remaining ? 0 : remaining - ticks;
    }
}
```

`clock_start` accepts 1–255 frames per tick and treats zero as one.
For example, use 20 for a tick every 20 frames. `clock_fps()` gives a
nominal second, 60 frames on NTSC or 50 on PAL and Dendy. A fixed
`NES_REGION` uses a constant. `SYS_ALL` reads the startup measurement
through `sys_region()`. These are frame counts, so real seconds can drift.

`clock_poll` returns **all** whole ticks due and retains the fractional
tick. It samples `nmi_frame_count`, the read-only volatile zero-page byte
that increments every NMI, including lag frames. Read it directly in C
or use `lda _nmi_frame_count` in ca65 (3 cycles). The existing
`nmi_frames()` accessor returns the same value.
While running, poll or pause at least every 255 NMIs. A wrap is safe,
but 256 elapsed NMIs look like zero. With NMI disabled the clock stops.

On entering a menu, use `clock_pause(&timer)` in place of the last poll
and apply its returned ticks. Polling or pausing again yields zero.
`clock_resume` skips the entire pause, preserving partial progress.
Resuming a running clock has no effect. `clock_reset` discards partial
progress and starts a full period, even from pause. The game controls
when to clear its own elapsed and countdown values.

In ca65 allocate `.res .sizeof(game_clock)`. For `_clock_start`, push
the pointer with `pushax`, then load the period into A using `clock_fps`
or an immediate value. Pass the pointer in A/X for the other calls.
`_clock_poll` and `_clock_pause` return the tick count in A.

### Reserving a ready frame for a large transfer

A game or library can decide after OAM DMA whether to defer **both**
`NMI_VBUF` and `NMI_PAL`. Include `nes/nmi.inc` and put a small predicate
in `NMI_RESERVE`. Perform the transfer in the usual `NMI_LIB` or `NMI_GAME`
slot, before the NES library restores the scroll registers.

```asm
.segment "NMI_RESERVE"
    lda strip_pending
    beq :+
    nmi_defer_uploads
:
```

The macro emits a three-byte, three-cycle jump to a label in `NMI_RESUME`
immediately before `NMI_LIB`. Leave that slot empty. The jump also bypasses
any later reservation predicates. Use one owner to arbitrate competing
large transfers. The slots cost no RAM or cycles when unused and import
neither upload module. Custom configs need both optional segments in
the same order as the supplied profiles.

A deferred queue stays intact. Check `vbuf_free()` before appending and
allow five header bytes per run. Palette edits coalesce until the next
unreserved ready frame. To guarantee service, publish a frame with no
reservation via `nmi_wait()` before starting another large transfer.
Budget all other NMI work separately, including hook saves and DMC stalls.

Use direct VRAM transfers with rendering off and exclusive PPU access.
`vram_read` primes the read buffer once. For immediate palette reads on
supporting PPUs use `vram_read_raw` and mask to six bits. `oam_get` returns
a byte offset that wraps at 64 sprites. `oam_full` distinguishes that case
from empty. Clear or set the cursor to resume appending.

### Clipped metasprites

Use `oam_meta_spr_clipped(int16 x, int16 y, const uint8 *frame)` when an
actor's screen origin can be outside the display. Pass physical screen Y.
The renderer converts it to OAM Y (physical Y minus one). The frame uses
the existing signed `dx,dy,tile,attr` records. The byte `$80` terminates
the list at a record's dx position. A dy of `$80` is an ordinary -128.

```c
/* Two 8x8 sprites sharing one screen-space origin. */
static const uint8 frame[] = {0,0,20,0, 8,0,21,0, 0x80};
oam_set(4); /* Preserve sprite zero. */
oam_meta_spr_clipped(screen_x, screen_y, frame);
oam_hide_rest();
```

Each record may enter OAM at X=0..255 and physical Y=1..239. Origins left
of X=0 or above Y=1 cannot be represented in OAM and the corresponding
tile record is omitted. A valid origin at the right or bottom edge
produces the normal PPU-clipped partial tile in either 8×8 or 8×16 mode.
Tiles and attributes pass through the routine. Rejected records consume
no sprite capacity, and the renderer stops immediately when OAM fills.
`oam_meta_spr` retains its wrapping byte-coordinate API and remains useful
for authored envelopes known to have representable origins.

For a display with a real sprite mask, use
`oam_meta_spr_clipped_bounds(x, y, frame, &limits)` with an
`oam_clip_bounds` containing inclusive X and OAM Y origin limits. For a
half-open visible rectangle [left,right) × [top,bottom) and sprite height
h=8 or 16, compute

- `min_x = max(0, left-7)`, `max_x = right-1`
- `min_oam_y = max(0, top-h)`, `max_oam_y = min(238, bottom-2)`

Use an inverted interval for an empty representable region. For example,
when PPUMASK hides sprites in the left eight pixels, `min_x=1` retains
sprites that overlap the window and physically clips their hidden pixels.
The bounds variant omits whole records based on these origin limits;
an interior pixel mask must be implemented by the display itself. The
caller supplies limits derived from the current sprite height. A maximum
OAM Y above 238 is clamped before rendering.

For direct ca65 calls, include `nes/oam.inc`. Store the frame pointer in
`oam_clip_data` and signed physical-screen origin words in `oam_clip_x`
and `oam_clip_y`, then call `oam_meta_clip_asm`. For bounded calls, also
copy the four limits into `oam_clip_limits` and call
`oam_meta_clip_bounds_asm`. These zero page workspaces are scratch.
All entries use the existing cursor and full flag, are mainline calls,
and leave NMI publication to the game. Standalone hosts with their own
OAM page/cursor can instantiate the same pure assembly kernel in
`nes/oam_clip_core.inc`.

The optional physical assembly kernel adds 138 CODE bytes and six
zero-page bytes; the bounded kernel adds 164 CODE bytes and ten
zero-page bytes including the shared six-byte workspace. Their C
adapters add 35 and 54 CODE bytes, respectively, plus normal cc65
stack helpers if absent. There is no extra OAM, BSS, or per-actor
allocation. Applications omitting these entries link none of their
code or state. See [performance and tests](docs/oam-clipping.md) for
the measured costs.

### Checked uploads and streaming

Use `vbuf_try_put`, `vbuf_try_write`, `vbuf_try_write_v`, `vbuf_try_fill` or
`vbuf_try_fill_v` in the main loop. Empty or oversized runs return false
without changing the queue. A run costs VBUF_HEAD bytes plus its payload.
The suffix `_v` selects an address increment of 32. The unchecked
`vbuf_fill_v` follows the existing void API. Keep a single queue producer.

For a large upload, initialize a `vbuf_stream` with the PPU address,
source pointer, remaining byte count and vertical flag. Each step returns
the number of bytes copied into the queue. A step with no room leaves
the job unchanged. Keep the source bank mapped while stepping and allow
the last queued run to flush before assuming it is visible.

```c
/* With nes/vbuf.h and nes/nmi.h. Run once per frame in the main loop. */
if (job.remaining) vbuf_stream_step(&job, 64);
nmi_wait();
```

For rendering-off uploads, `vram_unrle_checked(data, size, limit)` first
validates the stream in stable memory. The first byte is the tag. A tag
followed by a count repeats the last literal that many more times. A count
of zero terminates. Missing data, an initial repeat, a wrapping input range
or more than `limit` output bytes fails before any PPU write. Set the PPU
address, increment and destination limit yourself.

### Raster timing and input

* `split_scroll_timeout(x, y, polls)` shares a status-read budget between
  waiting for the previous sprite-zero hit to clear and the new hit to
  arrive. It returns false without writing scroll on timeout. Status reads
  reset the PPU latch. A hit needs overlapping opaque background and sprite
  zero pixels with both layers visible. Use `split_scroll` for the original
  unbounded wait.
* `nes/raster.h` and `nes/raster.inc` use the linked backend. MMC3 and MMC5
  supply scanline IRQs. Other boards return false. Install an IRQ callback,
  schedule `raster_at(line)` and call `irq_on()`. The NMI rearms the first
  split every frame. From the IRQ use `raster_next(lines)` for a relative
  delay or zero to stop this frame. Values above 239 fail; MMC5 also
  rejects line zero. `raster_off()` cancels future splits. MMC3 requires
  background at $0000 and 8x8 sprites at $1000. Both mappers acknowledge
  before IRQ_GAME. Keep other IRQ sources disabled or service them
  separately. These general-purpose IRQ hooks are not HBlank-bounded.
* For tightly timed effects, use the optional [HBlank programs](docs/hblank.md)
  (`nes/hblank.h` and `nes/hblank.inc`). The same compiled effect sequence
  uses IRQs on MMC3/MMC5 and bounded sprite-zero polling on other mappers.
* `pad_poll_bounded(port, max_reads)` requires two successive equal samples
  on port 0 or 1. On failure ignore previous edge flags, which remain intact.
  The bound limits retries and cannot guarantee an interference-free sample.
* `pad_four_score(players)` reads one [Four Score](https://www.nesdev.org/wiki/Controller_detection)
  snapshot. It fills four bytes in player order only if both signatures
  match. `pad_zapper(port)` samples [Zapper](https://www.nesdev.org/wiki/Zapper)
  light and trigger once, with both flags active high. Sample light at the
  appropriate point in the frame. Neither call alters normal pad history.

### Cartridge work RAM

`nes/wram.h` and `nes/wram.inc` expose `wram_kind()` and `wram_banks()`.
MMC3 supports one 8 KiB bank. MMC1 supports one, two or four banks with
matching wiring and CHR RAM for the larger variants. Other backends return
WRAM_NONE and fail operations without accessing the cartridge. Mapper 30
uses its separate flash API.

Use `-D __NES_BATTERY__=1` at link time for battery-backed WRAM. The
generic API preserves the header selection. Existing `mmc1_wram` and
`mmc3_wram` calls still request a battery when linked. WRAM_BATTERY
describes the image, without testing persistence on hardware.

`wram_read(bank, offset, dst, len)` and `wram_write(bank, offset, src, len)`
reject empty, wrapping or cross-bank ranges before changing the mapping.
Use allocated buffers in $0200–$07FF, or a mapped PRG ROM write source.
Successful calls leave WRAM disabled. For direct access, call
`wram_enable(bank)`, access $6000–$7FFF and call `wram_disable()`.
Keep mapper changes and WRAM access out of interrupt handlers during these
operations. Initialize and validate save contents in the game.

## Tests and new backends

`make check NES_LIB="$RETRO65/lib/nes.lib"` links all profiles, checks
invalid geometry and finalization, and emits runtime fixtures under
`build/check`. Run each .nes on a palette-readback-capable emulator and
inspect `_result` at the address in its .lbl. Zero means running, $50 means
success and other values identify the failing check in the fixture source.
The clock fixtures exercise real ready and lag NMIs on all profiles,
advance the counter for wrap and long stalls, and compare C and ca65 rates
for each region setting. The primitives run on all profiles and additional
WRAM variants. The
devices fixture expects Four Score input supplied by tests/run_fceux.py.
The save-reset fixtures verify battery-backed WRAM across a soft reset.
The CNROM fixture checks both ends of all four CHR banks, fixed PRG,
startup, NMI and invalid selections. It was verified with FCEUX and
Studio's NES WASM emulator.


With FCEUX 2.7 installed on PATH, run the regression ROMs headlessly in an
isolated temporary directory. These fixtures use its default PPU core for
immediate palette readback:

```sh
make check-runtime NES_LIB="$RETRO65/lib/nes.lib"
make check-zapper  # sim65 models all input bit patterns in RAM
```

To add a board, register its archive in Makefile and its profiles in
.pak.json. Supply a matching cfg, reset and vectors, cartridge header and
board_layout declaration, and the bank API including interrupt save/restore.
Reuse the shared push/pop includes where the window model matches. Provide
raster and WRAM backends or include the corresponding no_raster.inc and
no_wram.inc stubs. Keep
mapper-only functions in paired headers. Test switched data, interrupted
writes, vectors, metadata and timing on the target hardware or emulator.
