#ifndef NES_MAPPER_MMC2_H
#define NES_MAPPER_MMC2_H
#include <nes/sys.h>

/* Direct writes invalidate the related bank API shadows. CHR registers
   select 4 KiB physical banks; mirroring 0 is vertical, 1 horizontal. */
#define MMC2_PRG_BANK     (*(volatile uint8 *)0xa000)
#define MMC2_CHR_LOW_FD   (*(volatile uint8 *)0xb000)
#define MMC2_CHR_LOW_FE   (*(volatile uint8 *)0xc000)
#define MMC2_CHR_HIGH_FD  (*(volatile uint8 *)0xd000)
#define MMC2_CHR_HIGH_FE  (*(volatile uint8 *)0xe000)
#define MMC2_MIRROR       (*(volatile uint8 *)0xf000)

#endif
