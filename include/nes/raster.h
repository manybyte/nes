#ifndef NES_RASTER_H
#define NES_RASTER_H
#include <nes/sys.h>
#include <nes/hblank.h>

/* False on boards without scanline IRQ or for values above 239.
   Set irq_set_hook and enable IRQs and rendering. MMC5 cannot target line zero.
   MMC3 needs BG at $0000, 8x8 sprites at $1000. The library acknowledges mapper IRQs. */
bool __fastcall__ raster_at(uint8 scanline); /* rearm every NMI */
bool __fastcall__ raster_next(uint8 lines);  /* from IRQ, zero ends this frame */
bool __fastcall__ raster_off(void);          /* disable current and future splits */

#endif
