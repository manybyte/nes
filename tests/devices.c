#include <nes/nmi.h>
#include <nes/oam.h>
#include <nes/pad.h>
#include <nes/ppu.h>
#include <nes/split.h>
#include <nes/vram.h>

/* Nontransparent tile zero. Both BG and sprites use $0000. */
#pragma rodata-name(push, "CHARS")
const uint8 opaque[] = {255, 255, 255, 255, 255, 255, 255, 255};
#pragma rodata-name(pop)
volatile uint8 result;

static uint8 run(void)
{
    uint8 players[4];
    nmi_delay(4);
    if (!pad_four_score(players)) return 1;
    if (players[0] != PAD_A || players[1] != PAD_B ||
        players[2] != PAD_SELECT || players[3] != PAD_START) return 2;
    if (!pad_poll_bounded(0, 3) || pad_pressed(0) != PAD_A) return 3;
    if (pad_poll_bounded(0, 1) || pad_pressed(0) != PAD_A) return 4;
    if (pad_poll(0) != PAD_A || pad_pressed(0) || pad_released(0)) return 5;

    vram_addr(0x2000);
    vram_fill(0, 1024);
    oam_clear();
    oam_spr(64, 64, 0, 0);
    ppu_on();
    if (!split_scroll_timeout(8, 0, 4096)) return 6;
    if (split_scroll_timeout(0, 0, 1)) return 7;
    return 0x50;
}

int main(void)
{
    result = run();
    for (;;) {}
}
