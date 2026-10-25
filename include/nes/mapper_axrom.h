#ifndef NES_MAPPER_AXROM_H
#define NES_MAPPER_AXROM_H
#include <nes/sys.h>

#define AXROM_SCREEN_LOW  0
#define AXROM_SCREEN_HIGH 1

/* One-screen page select (register bit 4); the PRG bank is kept.
   Drives the same bit as bank_mirror(BANK_MIRROR_LOW/HIGH). */
void __fastcall__ axrom_screen(uint8 page);
uint8 __fastcall__ axrom_screen_get(void);

#endif
