#define NES_LIBRARY 1
#include <nes/vram.h>

bool __fastcall__ vram_unrle_checked(const uint8 *data, uint16 size, uint16 limit)
{
    const uint8 *p = data;
    uint8 tag, count;
    bool have_literal = false;
    if (!data || size < 3 || (uint16)data > (uint16)(0xffffu - (size - 1))) return false;
    tag = *p++;
    --size;
    while (size) {
        --size;
        if (*p++ == tag) {
            if (!size) return false;
            --size;
            count = *p++;
            if (!count) {
                vram_unrle(data);
                return true;
            }
            if (!have_literal) return false;
        } else {
            count = 1;
            have_literal = true;
        }
        if (count > limit) return false;
        limit -= count;
    }
    return false;
}
