#ifndef NES_HBLANK_H
#define NES_HBLANK_H
#include <nes/sys.h>

/* Compiled with the raster_* macros in nes/hblank.inc. These effects own
   mapper IRQs (MMC3/MMC5) or sprite zero (other boards). DMC must be idle.
   Call set in mainline, then run once after each nmi_wait. Native events
   arm at the next NMI and run asynchronously. Software run returns false
   if it missed its marker. */
typedef struct raster_program raster_program;
bool __fastcall__ raster_set(const raster_program *program);
bool __fastcall__ raster_run(void);
void __fastcall__ raster_stop(void);
/* High byte = marker scanline, low byte = marker X; $FFFF if unused. */
uint16 __fastcall__ raster_marker(void);

/* Prepare live scroll values during mainline before the next frame. */
typedef struct { uint8 high, y, x, low; } raster_scroll_values;
bool __fastcall__ raster_scroll_prepare(raster_scroll_values *values, uint16 x, uint16 y);

#endif
