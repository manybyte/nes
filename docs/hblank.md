# Timed HBlank effects

Use a raster program to change the presentation partway down the screen. For example, you can give a HUD its own scroll position, change the background pattern table or tint part of the display.

Build the effect list in assembly with `nes/hblank.inc`, then select it from C or assembly. MMC3 and MMC5 use mapper IRQs, while other supported boards synchronize on sprite zero. The same program format works on either backend.

## Write an effect program

```asm
.include "nes/hblank.inc"
.segment "CODE"
raster_begin _level_effects, 32, RASTER_MARKER_X, NES_REGION
    raster_mask 32, $3e
    raster_scroll 64, 16, 0
    raster_mask 208, $1e
raster_end
```

Each effect takes place in the HBlank following the specified visible scanline. Author events in ascending order within lines 1–239, with at least three scanlines between successive events. A final mask can turn rendering off.

Compile the program with the game's selected region and mapper. The macros validate the event sequence, allowed operations and static bank selections.

## Install and run it

```c
#include <nes/hblank.h>
#include <nes/nmi.h>
#include <nes/oam.h>
#include <nes/irq.h>

extern const raster_program level_effects;

/* During display setup, with rendering off. */
if (raster_set(&level_effects)) {
    uint16 marker = raster_marker();
    if (marker != 0xffff) {
        OAM_BUF[0].x = (uint8)marker;
        OAM_BUF[0].y = (uint8)(marker >> 8) - 1;
        OAM_BUF[0].tile = marker_tile;
        OAM_BUF[0].attr = 0;
    }
    irq_on();
}

/* In the frame loop, after publishing the prepared frame. */
nmi_wait();
raster_run();
```

`raster_set` replaces any previous program and returns false for an invalid descriptor, wrong region, active DMC playback or unsupported mapper state. Keep sprite zero reserved when `raster_marker()` returns a position. Its low byte is physical X and its high byte is the marker scanline. The marker must overlap an opaque background pixel with both rendering layers enabled.

On software-backed boards, `raster_run()` waits for the marker and runs through the last effect. Call it early enough to catch the marker every frame. A missed synchronization returns false without applying effects. Native IRQ programs run independently and rearm each NMI, including lag frames; `raster_run()` reports whether they are armed.

Call `raster_stop()` when leaving the scene.

## Available effects

| Assembly macro | Use |
| --- | --- |
| `raster_mask line, mask` | Change PPUMASK, including grayscale and emphasis. Place a rendering-off mask last. |
| `raster_ctrl line, ctrl` | Change PPUCTRL, keeping NMI enabled. |
| `raster_scroll line, x, y` | Select a scroll position in the logical 512×480 PPU space. |
| `raster_scroll_data line, data` | Use a live `raster_scroll_values` record. Fill it with `raster_scroll_prepare`. |
| `raster_chr_m30 line, bank` | Select a Mapper 30 CHR page while preserving PRG and mirroring. |
| `raster_chr_mmc3 line, reg, bank` | Select MMC3 native register 0–5. Registers 0 and 1 require even banks. |
| `raster_chr_mmc5_bg line, slot, bank` | Select an MMC5 background 1 KiB slot 0–3. |

Update live scroll records before their event is armed and keep them stable through the frame. The NES runtime restores its ordinary PPUCTRL, PPUMASK and scroll shadows at NMI. CHR mapper selections persist until the graphics owner restores them.

## Sharing the display

Keep DMC playback idle while a program is active and avoid competing PPU or mapper writes. Native programs own the mapper IRQ until stopped. Disable APU frame IRQ and other IRQ sources during use. MMC3 requires background patterns at $0000 and 8×8 sprites at $1000. MMC5 background CHR effects require 1 KiB CHR mode and 8×16 sprites. Mapper 30 four-screen mode reserves CHR page 3.

If Cube's scrolling profile needs sprite zero for its own split, both features must coordinate use of that marker. Four-screen Cube has all OAM slots available.

Software raster programs occupy the main thread between the first synchronization and the final effect. Group nearby effects to leave time for game updates. Native MMC5 timing uses the hardware scanline counter; the optional `NES_RASTER_MMC5_OFFSET` setting is provided for emulator calibration. Physical cartridge timing remains to be verified.

[API index](api.md)
