#ifndef NES_MAPPER_MMC3_H
#define NES_MAPPER_MMC3_H
#include <nes/sys.h>

#define MMC3_CHR_2K_0000   0
#define MMC3_CHR_2K_0800   1
#define MMC3_CHR_1K_1000   2
#define MMC3_CHR_1K_1400   3
#define MMC3_CHR_1K_1800   4
#define MMC3_CHR_1K_1C00   5
#define MMC3_WRAM_OFF      0x00
#define MMC3_WRAM_ON       0x80
#define MMC3_WRAM_READONLY 0xC0

/* CHR register R0-R5, named by where it maps before A12 inversion; banks count 1 KB pages. */
void __fastcall__ mmc3_chr(uint8 reg, uint8 bank);
uint8 __fastcall__ mmc3_chr_get(uint8 reg);
/* Swaps the 2 KB and 1 KB halves of the pattern tables. */
void __fastcall__ mmc3_chr_invert(bool on);
/* Save RAM mode; linking it marks the cartridge battery-backed. */
void __fastcall__ mmc3_wram(uint8 mode);
/* The first split of every frame fires before `scanline` draws; IRQs need irq_on, rendering on,
   background patterns at $0000 and sprite patterns at $1000. */
void __fastcall__ mmc3_irq_at(uint8 scanline);
/* From the IRQ, the next split `lines` lines later, counted from the line the call runs on; 0 ends the frame's splits. */
void __fastcall__ mmc3_irq_next(uint8 lines);
/* No more splits, this frame or later ones. */
void __fastcall__ mmc3_irq_off(void);
void __fastcall__ mmc3_irq_ack(void);

#endif
