#include <nes/wram.h>

volatile uint8 result;
static const uint8 stamp[4] = {0x53, 0x41, 0x56, 0x45};
static uint8 saved[4];

int main(void)
{
    if (wram_kind() != WRAM_BATTERY || !wram_read(0, 0x100, saved, sizeof(saved))) {
        result = 0x46;
    } else if (saved[0] == stamp[0] && saved[1] == stamp[1] &&
               saved[2] == stamp[2] && saved[3] == stamp[3]) {
        result = 0x50;
    } else if (wram_write(0, 0x100, stamp, sizeof(stamp))) {
        result = 0x41; /* The harness resets the console, then expects $50. */
    } else {
        result = 0x47;
    }
    for (;;) {}
}
