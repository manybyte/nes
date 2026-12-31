/* sim65 supplies plain RAM at both controller addresses. Test the actual
   assembly reader for every raw input without a physical light gun. */
#define NES_LIBRARY 1
#include <nes/pad.h>

int main(void)
{
    uint8 raw = 0;
    do {
        PAD_PORT1 = raw;
        PAD_PORT2 = ~raw;
        if (pad_zapper(0) != ((raw ^ 8) & 24)) return 1;
        if (pad_zapper(1) != ((~raw ^ 8) & 24)) return 2;
        if (pad_zapper(2)) return 3;
    } while (++raw);
    return 0;
}
