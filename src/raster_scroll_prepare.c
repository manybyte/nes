#define NES_LIBRARY 1
#include <nes/hblank.h>

bool __fastcall__ raster_scroll_prepare(raster_scroll_values *values, uint16 x, uint16 y)
{
    uint8 high = 0;
    if (x >= 512 || y >= 480) return false;
    if (x >= 256) high = 4;
    if (y >= 240) {
        high |= 8;
        y -= 240;
    }
    values->high = high;
    values->y = (uint8)y;
    values->x = (uint8)x;
    values->low = ((uint8)y & 0xf8) << 2 | ((uint8)x >> 3);
    return true;
}
