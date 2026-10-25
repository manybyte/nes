#include <nes/nmi.h>
#include <nes/ppu.h>
#include <nes/oam.h>
#include <nes/vram.h>
#include <nes/rand.h>
#include <nes/split.h>
#include <nes/sys.h>
#include "test.h"

#ifndef EXPECT_REGION
#define EXPECT_REGION SYS_NTSC
#endif

#define SEED 0x1234
#define DRAWS_U16 8
#define DRAWS_U8 4
#define SEED_ZERO_FIRST 0x7C41

#define TILE_SOLID 0x30
#define BLANK 0x00
#define NT_ROWS 30
#define NT_COLS 32
#define SOLID_ROWS 15
#define SOLID_COLS 16
#define AT_BYTES 64

#define STATUS_HIT 0x40
#define STATUS_VBLANK 0x80

#define SPR_X 96
#define ROW_HIGH 4
#define ROW_LOW 12
#define SETTLE_FRAMES 2

#define SOLID_Y 120
#define SOLID_X 128
#define STEP 8

static const uint16 WANT_U16[DRAWS_U16] = {
    0x396E, 0x0A53, 0x391F, 0xC273, 0xDC72, 0xBA83, 0x0267, 0x1F61,
};

static const uint8 WANT_U8[DRAWS_U8] = {
    0x77, 0xEE, 0x57, 0x57,
};

static void expect_sequence(uint8 code)
{
    uint8 i;

    rand_seed(SEED);
    for (i = 0; i < DRAWS_U16; ++i) {
        if (rand_u16() != WANT_U16[i]) {
            test_fail(code);
        }
    }
    for (i = 0; i < DRAWS_U8; ++i) {
        if (rand_u8() != WANT_U8[i]) {
            test_fail(code + 1);
        }
    }
}

static void rand_calls(void)
{
    expect_sequence(1);
    expect_sequence(3);
    rand_seed(0);
    if (rand_u16() != SEED_ZERO_FIRST) {
        test_fail(5);
    }
    rand_seed(1);
    if (rand_u16() != SEED_ZERO_FIRST) {
        test_fail(6);
    }
}

static void region_calls(void)
{
    if (sys_region() != EXPECT_REGION) {
        test_fail(7);
    }
}

static void draw_field(void)
{
    uint8 row;

    vram_addr(PPU_NT_ADDR(0, 0, 0));
    for (row = 0; row < NT_ROWS; ++row) {
        vram_fill(row < SOLID_ROWS ? TILE_SOLID : BLANK, SOLID_COLS);
        vram_fill(BLANK, NT_COLS - SOLID_COLS);
    }
    vram_fill(BLANK, AT_BYTES);
}

static void place_sprite0(uint8 row)
{
    oam_clear();
    oam_spr(SPR_X, row * 8 - 1, TILE_SOLID, 0);
    nmi_delay(SETTLE_FRAMES);
}

static uint16 lines_after_split(uint8 row, uint8 code)
{
    uint8 frame;
    uint8 status;
    uint16 spins = 0;

    place_sprite0(row);
    ppu_scroll(0, 0);
    nmi_wait();
    frame = nmi_frames();
    split_scroll(0, 0);
    status = PPU_STATUS;
    if (nmi_frames() != frame) {
        test_fail(code);
    }
    if ((status & STATUS_HIT) == 0) {
        test_fail(code + 1);
    }
    if ((status & STATUS_VBLANK) != 0) {
        test_fail(code + 2);
    }
    while (nmi_frames() == frame) {
        ++spins;
    }
    return spins;
}

static void split_follows_hit(void)
{
    uint16 high;
    uint16 low;

    high = lines_after_split(ROW_HIGH, 10);
    low = lines_after_split(ROW_LOW, 13);
    if (low == 0 || high <= low + (low >> 2)) {
        test_fail(16);
    }
}

static uint8 next_frame_hits(uint16 x, uint16 y)
{
    uint8 status;
    uint8 hit;

    ppu_scroll(0, 0);
    nmi_wait();
    split_scroll(x, y);
    PPU_CTRL = ppu_get_ctrl() & ~PPU_CTRL_NMI;
    while ((PPU_STATUS & STATUS_HIT) != 0) {
    }
    for (;;) {
        status = PPU_STATUS;
        if ((status & STATUS_HIT) != 0) {
            hit = true;
            break;
        }
        if ((status & STATUS_VBLANK) != 0) {
            hit = false;
            break;
        }
    }
    PPU_CTRL = ppu_get_ctrl();
    return hit;
}

static void split_scroll_lands(void)
{
    place_sprite0(ROW_LOW);
    if (!next_frame_hits(0, 0)) {
        test_fail(20);
    }
    if (next_frame_hits(0, SOLID_Y)) {
        test_fail(21);
    }
    if (next_frame_hits(SOLID_X, 0)) {
        test_fail(22);
    }
    if (!next_frame_hits(STEP, STEP)) {
        test_fail(23);
    }
}

int main(void)
{
    rand_calls();
    region_calls();
    draw_field();
    ppu_on();
    split_follows_hit();
    split_scroll_lands();
    test_pass();
    return 0;
}
