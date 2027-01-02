# Pattern tables and CHR banking

CHR contains the patterns the PPU uses for background tiles and sprites. When your cartridge has banked CHR memory, you can change which patterns the PPU sees while keeping the nametable's tile IDs and sprite records the same.

Use `nes/chr.h` in C or `nes/chr.inc` in assembly. The library supplies the operations the selected cartridge supports.

## Select a bank

```c
#include <nes/chr.h>

/* Select a complete page, on a board with banked CHR. */
chr_map_8k(1);

/* On a mapper supporting 4 KiB windows, select bank 3 at $1000. */
chr_map_4k(1, 3);
```

The bank number is measured in units of the requested window size. For example, a 4 KiB window has slots 0 and 1, starting at PPU addresses $0000 and $1000. Checked calls return true when the selection succeeds and false for a bank, slot or topology that is unavailable. Invalid requests preserve the mapping.

In assembly, constant requests validate the address, bank and configured board at link time. Runtime mode and role constraints still apply.

```asm
.include "nes/chr.inc"
chr_map 8, $0000, 1
```

For dynamic assembly window calls, pass bank low/high in A/X and slot in Y. Whole-page calls need only A/X. The result is A=0 or 1, X=0. C uses the declared fastcall functions.

## Choose a window for your cartridge

| Mapper | Available windows | Graphics capacity |
| --- | --- | --- |
| NROM, UxROM, AxROM | Fixed 8 KiB page | 8 KiB |
| CNROM | 8 KiB | 32 KiB ROM |
| Mapper 30 | 8 KiB, frame 8 KiB | 32 KiB RAM; 24 KiB usable for graphics with four-screen mirroring |
| A53 | 8 KiB, frame 8 KiB | Up to 32 KiB RAM |
| MMC1 | 4 KiB in split mode, 8 KiB in either mode | Up to 128 KiB ROM; CHR-RAM and 512 KiB PRG profiles have 8 KiB RAM |
| MMC2, MMC4 | 4 KiB latch pair or individual latch, 8 KiB | Up to 128 KiB ROM |
| MMC3 | 1 KiB in the native 1 KiB half, contiguous 2/4/8 KiB | Up to 256 KiB, depending on configured memory |
| MMC5 | 1/2/4/8 KiB in the selected global mode | 8 KiB–1 MiB ROM |

An unsupported operation fails to link. Use `CHR_HAS_1K`, `CHR_HAS_2K`, `CHR_HAS_4K`, `CHR_HAS_LATCHES`, `CHR_HAS_ROLES` and `CHR_HAS_FRAME_8K` with the mapper number to select supported code at build time. Fixed CHR boards accept page 0 as a no-op.

The actual memory capacity is configured by the cartridge header and linker layout. MMC1 and MMC3 accept banked `CHR0`… segments for larger CHR ROM images, or `CHARS` for the same storage. Set the appropriate CHR geometry in the linker config.

### MMC1, MMC2 and MMC4

Set MMC1's 4 KiB mode before using separate windows. Its checked CHR calls preserve PRG and WRAM selection fields.

MMC2 and MMC4 select patterns through PPU-address latches. `chr_map_4k` maps both latch alternatives of a half to the same bank. Use `chr_map_4k_latch(slot, bank)` to select the alternatives independently. Slots 0–3 correspond to low FD, low FE, high FD and high FE.

### MMC3

MMC3 supports native 1 KiB and 2 KiB registers. CHR inversion determines which half of the pattern table supports individual 1 KiB windows. Configure inversion before drawing, then use contiguous 2/4/8 KiB calls or map individual supported 1 KiB slots.

### MMC5

Choose the mapper's global CHR mode with rendering off. In normal 8×8 sprite mode, set A serves both layers. For separate sprite and background patterns, configure 8×16 sprite mode in the PPUCTRL shadow and select the corresponding role.

```c
mmc5_chr_mode(CHR_MODE_1K);
chr_map_sprite_1k(0, 258);
chr_map_bg_1k(0, 259);
```

Set B repeats its 1/2/4 KiB mappings across both pattern-table addresses. An 8 KiB mode has one slot per set. In 8×16 mode PPUDATA reads use the last selected set. Extended attributes and the MMC5 vertical split use their own hardware mapping. Whole-page selection via `chr_map_8k` returns the mapper to shared 8 KiB mode.

## Preload and publish graphics pages

For CHR RAM boards with multiple pages, turn rendering off and suspend interrupt-side CHR selection while loading each page. Select the page, set the PPU address and write its patterns. When returning to play, use the frame owner on Mapper 30 or A53 to publish the selected page with the display.

```c
/* Mapper 30 or A53, after preloading pages. */
chr_frame_8k(next_page);
nmi_wait();
```

The equivalent constant assembly request is `chr_frame 1`. The persistent selection is applied in `NMI_MAP`, including lag frames. Mapper 30 four-screen mode reserves bank 3 for nametables.

Use one graphics owner for CHR changes. Configure global mode and inversion while rendering is off. PRG/data-only interrupts may run during selection. Coordinate any mainline, NMI and IRQ operations that change the pattern tables, especially grouped MMC3 writes and MMC5's upper-bank/register pair.

Use `chr_get_8k()` to read the known contiguous whole-page mapping, or `CHR_BANK_UNKNOWN` when a split selection prevents identifying one. `bank_chr_get()` returns the native whole-bank anchor.

For custom Mapper 30 and A53 linker configurations using the frame owner, retain `IRQ_FRAME_SAVE` before `IRQ_SAVE` and `IRQ_FRAME_RESTORE` after `IRQ_RESTORE`, both in fixed ROM with `remove_dead = no`.

For authored scene animations that use the same tile IDs throughout, see [NES Game background animation](https://github.com/manybyte/nes-game/blob/main/docs/background-animation.md).

[API index](api.md)
