# HBlank effect programs

The optional `nes/hblank.h` API accepts an assembly-authored, read-only
program descriptor. It selects the board backend at link time. No new NMI,
IRQ or RAM contribution is linked by a game that does not reference it.
Programs can contain multiple independent effects, with immutable scanline
positions and compile-time checked operation costs. A position names the
HBlank **following the specified visible scanline**.

```asm
.include "nes/hblank.inc"
.segment "CODE"
raster_begin _level_effects, 32, RASTER_MARKER_X, NES_REGION
    raster_mask 32, $3e
    raster_scroll 64, 16, 0
    raster_mask 208, $1e
raster_end
```

```c
#include <nes/hblank.h>
#include <nes/nmi.h>
#include <nes/oam.h>
#include <nes/irq.h>

extern const raster_program level_effects;

/* Before enabling rendering; choose the appropriate regional program. */
if (raster_set(&level_effects)) {
    uint16 marker = raster_marker();
    if (marker != 0xffff) {
        OAM_BUF[0].x = (uint8)marker;
        OAM_BUF[0].y = (uint8)(marker >> 8) - 1;
        OAM_BUF[0].tile = marker_tile;
        OAM_BUF[0].attr = 0;
    }
    irq_on();                   /* for hardware-backed programs */
}
/* In the normal loop, after preparing the frame and waiting for NMI: */
nmi_wait();
raster_run();
```

`raster_set` selects a generated descriptor, checks its region, and cancels
any previous raster program. Configure it with rendering off. It returns
false for null, mismatched region, active DMC playback or unsupported mapper-specific state.
`raster_marker` returns physical X in the low byte and scanline in the high
byte, or `$FFFF` when no marker is needed. `raster_stop` disarms the program.
For software, call `raster_run` before the marker every frame. It blocks
through the last effect and returns false without effects if synchronization
is missed. On hardware, `raster_run` reports the armed state and returns
immediately; the NMI arms the first event every frame, including lag.

## Effects

| Macro | Operation |
| --- | --- |
| `raster_mask line, mask` | Write PPUMASK; a rendering-off mask must be the last effect. |
| `raster_ctrl line, ctrl` | Write PPUCTRL, including pattern-table selection. NMI must stay enabled. MMC3 requires BG $0000, 8x8 sprites $1000 throughout. |
| `raster_scroll line, x, y` | Full scroll split in 512×480 logical PPU coordinates. |
| `raster_scroll_data line, data` | Same split with live caller-owned four-byte `raster_scroll_values` (prepare with `raster_scroll_prepare`). |
| `raster_chr_m30 line, bank` | One complete bus-conflict-safe Mapper 30 CHR selection, preserving PRG and mirroring. Four-screen bank 3 is reserved. |
| `raster_chr_mmc3 line, reg, bank` | Native MMC3 CHR register 0–5, with even banks for 2 KiB registers 0 and 1. Preserves the interrupted register selector. |
| `raster_chr_mmc5_bg line, slot, bank` | Native MMC5 background 1 KiB slot 0–3, including upper bank bits. Select CHR mode 3 and 8x16 sprites before `raster_set`, and keep that mode for the program. |

Scroll preloads the first two address/scroll latch writes during the previous
visible part of that scanline; the final scroll and address writes are the
HBlank-critical pair. All other effects have a single critical write. CHR
selection validates bank bounds and updates the applicable mapper shadow.
Mapper-specific operations link only on the appropriate mapper. Other CHR
arrangements use the PPU pattern-table selector or existing CHR APIs outside
HBlank. `raster_scroll_prepare` validates the physical coordinate range before
writing the four-byte record. Update live records before their event is armed
and keep them stable through the frame; a native IRQ copies the next record
when it arms it.

An event must follow the anchor and the previous event, lie in lines 1–239,
and be at least three scanlines from the previous event. Compilation rejects
bad intervals, impossible first-event timing, forbidden masks, invalid static
coordinates/banks and conflicting MMC3/MMC5 PPU control. A sequence spends
CPU cycles during the visible scan, but only its critical register writes
use the HBlank window. The ordinary NMI PPU shadows restore the initial
scroll, PPUCTRL and PPUMASK; mapper CHR banks persist until the game restores
its initial mapping (e.g. in VBlank). Do not write PPU registers concurrently
with the program. Arbitrary callbacks are not permitted in timed effects.

## Board timing

- MMC3 schedules each IRQ one scanline ahead of the critical write, reloading
  the next target before the ensuing counter edge. The dedicated IRQ prefix
  precedes generic bank-save and callback slots, then returns through the
  ordinary register restore. MMC5 uses its line-start IRQ and a region-specific
  calibrated delay. Both native backends let mainline execution continue
  between effects, and own the mapper IRQ while armed. Do not enable other
  IRQ sources, including APU frame IRQ, or mix the generic raster IRQ scheduler with an active program.
- On NROM, CNROM, UNROM, MMC1, MMC2, MMC4, AxROM, Mapper 30 and A53 the bounded
  sprite-zero poll anchors the program and generates constant-cycle delays.
  It masks ordinary IRQs during the program, preserves the caller's IRQ flag,
  and times out even if sprite zero never hits. It costs mainline time from
  synchronization through the last effect; shortly spaced effects are more
  practical than spanning much of the screen. Sprite zero must overlap an
  opaque background at the declared X/scanline. Cube profiles that already
  reserve a raster marker require coordination with their renderer; independent
  sprite-zero programs cannot both own it. Four-screen Cube does not reserve it.
- Timing assumes DMC DMA is idle (setup rejects active DMC, as does software run) and other code does not change rendering or
  mapper registers during the sequence. Native programs should be configured
  with rendering off; they cannot intercept arbitrary IRQ sources safely.
  The hardware NTSC/PAL/Dendy timings use different calibrated delays. Ares
  reports MMC5 scanline IRQs one visible line early relative to its documented
  hardware counter. `NES_RASTER_MMC5_OFFSET=1` is an explicit emulator test
  calibration; the native default is zero for the hardware counter. Physical
  cartridge timing and this offset have not yet been verified on hardware.

## Verification

`make check-hblank NES_LIB=../retro65/lib/nes.lib ARES_FC=<beam-trace core>`
compiles all 11 board-family profiles for NTSC, PAL and Dendy plus the seven
alternate cartridge profiles for NTSC. It checks the critical writes via PPU
beam positions, and stop, missing-marker timeout and invalid input paths.
