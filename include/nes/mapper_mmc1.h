#ifndef NES_MAPPER_MMC1_H
#define NES_MAPPER_MMC1_H
#include <nes/sys.h>

#define MMC1_MIRROR_LOW    0x00
#define MMC1_MIRROR_HIGH   0x01
#define MMC1_MIRROR_V      0x02
#define MMC1_MIRROR_H      0x03
#define MMC1_PRG_32K       0x00
#define MMC1_PRG_FIX_FIRST 0x08
#define MMC1_PRG_FIX_LAST  0x0C
#define MMC1_CHR_8K        0x00
#define MMC1_CHR_4K        0x10

/* The full control register. C code needs the PRG mode left at MMC1_PRG_FIX_LAST. */
void __fastcall__ mmc1_control(uint8 value);
uint8 __fastcall__ mmc1_control_get(void);
/* 4 KB CHR banks at $0000 and $1000; 0-1 on CHR-RAM boards. */
void __fastcall__ mmc1_chr0(uint8 bank);
void __fastcall__ mmc1_chr1(uint8 bank);
/* Banks the vblank sets at the top of every frame, so a switch made mid-frame reverts. */
void __fastcall__ mmc1_chr_frame(uint8 chr0, uint8 chr1);
/* Save RAM write enable; linking it marks the cartridge battery-backed. */
void __fastcall__ mmc1_wram(bool enable);
/* 8 KB save-RAM bank at $6000: 0-1 on a 16 KB board, 0-3 on a 32 KB board. */
void __fastcall__ mmc1_wram_bank(uint8 bank);
/* Resets the shift register and puts the control register back to the library default. */
void __fastcall__ mmc1_reset(void);

#endif
