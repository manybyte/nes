#ifndef NES_SPLIT_H
#define NES_SPLIT_H
#include <nes/sys.h>

void __fastcall__ split_scroll(uint16 x, uint16 y);

/* Shared budget for waiting for sprite 0 clear then hit. Zero does
   nothing. False means no scroll writes. Status reads reset the PPU latch. */
bool __fastcall__ split_scroll_timeout(uint16 x, uint16 y, uint16 polls);

#endif
