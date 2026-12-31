#ifndef NES_MAPPER_MMC4_H
#define NES_MAPPER_MMC4_H
#include <nes/sys.h>

/* Direct writes invalidate the related bank API shadows. CHR registers
   select 4 KiB physical banks; mirroring 0 is vertical, 1 horizontal. */
#define MMC4_PRG_BANK     (*(volatile uint8 *)0xa000)
#define MMC4_CHR_LOW_FD   (*(volatile uint8 *)0xb000)
#define MMC4_CHR_LOW_FE   (*(volatile uint8 *)0xc000)
#define MMC4_CHR_HIGH_FD  (*(volatile uint8 *)0xd000)
#define MMC4_CHR_HIGH_FE  (*(volatile uint8 *)0xe000)
#define MMC4_MIRROR       (*(volatile uint8 *)0xf000)

/* 8 KiB WRAM is always accessible on the standard MMC4 board. */
#define MMC4_WRAM ((volatile uint8 *)0x6000)

#endif
