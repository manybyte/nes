# libnes

NES primitives for cc65 C and ca65 assembly. Use retro65 with a linker that supports
`--remove-dead` and `remove_dead` segments. The native build was tested with
cc65 V2.19 from retro65 revision `a6530f469`, GNU Make, and Python 3.

## Build a cartridge

Put retro65's bin directory on PATH and set RETRO65 to its installation root.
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
`nes/*.inc` as needed. Link the chosen libnes archive before retro65's nes.lib.
When using packaged files without the Makefile, run both steps below.

```sh
ld65 --remove-dead -C cfg/libnes-mmc1-512k.cfg -o game.linked game.o \
    lib/libnes-mmc1.lib "$RETRO65/lib/nes.lib"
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
| mmc3, mmc3-512k | 4 | 256, 512 | 8 KiB at $8000 and $A000 | 8 KiB RAM | 8 KiB |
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
must match the physical board. MMC1 and MMC3 start with WRAM disabled.
Use the mapper APIs to enable $6000–$7FFF and initialize saves explicitly.
MMC1 can address up to four 8 KiB WRAM banks with compatible wiring.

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
* `bank_data` aliases PRG except on MMC3 ($A000). Fixed NROM and CNROM ignore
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
IRQ_LIB, IRQ_GAME and IRQ_GAME_C run between save and restore. Assembly
fragments in these slots and STARTUP_GAME fall through. Preserve interrupted
scratch state and acknowledge IRQ sources. C hook wrappers save 24 cc65
scratch bytes on the hardware stack. Use assembly slots for tight timing.

Use direct VRAM transfers with rendering off and exclusive PPU access.
`vram_read` primes the read buffer once. For immediate palette reads on
supporting PPUs use `vram_read_raw` and mask to six bits. `oam_get` returns
a byte offset that wraps at 64 sprites. `oam_full` distinguishes that case
from empty. Clear or set the cursor to resume appending.

## Tests and new backends

`make check NES_LIB="$RETRO65/lib/nes.lib"` links all profiles, checks
invalid geometry and finalization, and emits runtime fixtures under
`build/check`. Run each .nes on a palette-readback-capable emulator and
inspect `_result` at the address in its .lbl. Zero means running, $50 means
success and other values identify the failing check in tests/boundary.c
or tests/cnrom.c. The CNROM fixture checks both ends of all four CHR
banks, fixed PRG, startup, NMI and invalid selections. It was verified
with FCEUX. Studio's NES WASM emulator does not implement mapper 3.


With FCEUX 2.7 installed on PATH, run the regression ROMs headlessly in an
isolated temporary directory. These fixtures use its default PPU core for
immediate palette readback:

```sh
make check-runtime NES_LIB="$RETRO65/lib/nes.lib"
```

To add a board, register its archive in Makefile and its profiles in
.pak.json. Supply a matching cfg, reset and vectors, cartridge header and
board_layout declaration, and the bank API including interrupt save/restore.
Reuse the shared push/pop includes where the window model matches. Keep
mapper-only functions in paired headers. Test switched data, interrupted
writes, vectors, metadata and timing on the target hardware or emulator.
