#include <nes/nmi.h>
#include <nes/ppu.h>
#include <nes/oam.h>
#include "test.h"

#define OAM_ADDR (*(volatile uint8 *)0x2003)
#define OAM_DATA (*(volatile uint8 *)0x2004)

#define SPRITES 64
#define OAM_BYTES 256
#define ENTRY 4
#define FIELD_Y 0
#define FIELD_ATTR 2
#define ATTR_READ_MASK 0xE3
#define HIDDEN_Y 0xFF
#define OFFSCREEN_Y 0xEF

#define SINGLES 59
#define META_PARTS 5
#define META_END 0x80

#define META1_X 120
#define META1_Y 100
#define META2_X 64
#define META2_Y 160

#define SET_INDEX 23
#define SET_CURSOR 20
#define LONE_X 200
#define LONE_Y 40
#define LONE_TILE 0x7E
#define LONE_ATTR (OAM_FLIP_H | OAM_BEHIND | 3)
#define FRAME2_END (SET_CURSOR + ENTRY + META_PARTS * ENTRY)

static const uint8 META1[] = {
    0, 0, 0x60, 0,
    8, 0, 0x61, 1,
    (uint8)-8, 0, 0x62, 2,
    0, 8, 0x63, OAM_FLIP_H,
    8, (uint8)-8, 0x64, OAM_FLIP_V | 3,
    META_END
};

static const uint8 META2[] = {
    0, 0, 0x70, OAM_BEHIND,
    (uint8)-8, (uint8)-8, 0x71, OAM_FLIP_H | OAM_FLIP_V,
    16, 0, 0x72, 1,
    0, 16, 0x73, 2,
    (uint8)-16, 4, 0x74, OAM_FLIP_V | OAM_BEHIND | 3,
    META_END
};

static uint8 want[OAM_BYTES];

static uint8 single_x(uint8 i)
{
    return i << 2;
}

static uint8 single_y(uint8 i)
{
    return 8 + i * 3;
}

static uint8 single_tile(uint8 i)
{
    return i + 1;
}

static uint8 single_attr(uint8 i)
{
    return i ^ 0x5A;
}

static void put(uint8 at, uint8 x, uint8 y, uint8 tile, uint8 attr)
{
    want[at + FIELD_Y] = y;
    want[at + 1] = tile;
    want[at + FIELD_ATTR] = attr;
    want[at + 3] = x;
}

static void put_meta(uint8 at, uint8 x, uint8 y, const uint8 *data)
{
    uint8 k;

    for (k = 0; k < META_PARTS * ENTRY; k += ENTRY) {
        put(at + k, x + data[k], y + data[k + 1], data[k + 2], data[k + 3]);
    }
}

static uint8 read_oam(uint8 at)
{
    OAM_ADDR = at;
    return OAM_DATA;
}

static void expect_buffer(uint8 code)
{
    uint16 i;

    for (i = 0; i < OAM_BYTES; ++i) {
        if ((i & 3) == FIELD_Y && want[i] == HIDDEN_Y) {
            if (OAM_BUF[i >> 2].y < OFFSCREEN_Y) {
                test_fail(code);
            }
        } else if (((uint8 *)OAM_BUF)[i] != want[i]) {
            test_fail(code);
        }
    }
}

static void expect_oam(uint8 code)
{
    uint16 i;
    uint8 got;
    uint8 expected;

    for (i = 0; i < OAM_BYTES; ++i) {
        got = read_oam((uint8)i);
        expected = want[i];
        if ((i & 3) == FIELD_ATTR) {
            got &= ATTR_READ_MASK;
            expected &= ATTR_READ_MASK;
        }
        if ((i & 3) == FIELD_Y && expected == HIDDEN_Y) {
            if (got < OFFSCREEN_Y) {
                test_fail(code);
            }
        } else if (got != expected) {
            test_fail(code);
        }
    }
}

static void show_and_check(uint8 buffer_code, uint8 oam_code)
{
    expect_buffer(buffer_code);
    nmi_wait();
    ppu_off();
    expect_oam(oam_code);
}

static void cursor_calls(void)
{
    uint16 i;

    oam_clear();
    if (oam_get() != 0) {
        test_fail(1);
    }
    for (i = 0; i < SPRITES; ++i) {
        if (OAM_BUF[i].y != HIDDEN_Y) {
            test_fail(2);
        }
    }
    oam_set(SET_INDEX);
    if (oam_get() != SET_CURSOR) {
        test_fail(3);
    }
    oam_set(0);
    if (oam_get() != 0) {
        test_fail(3);
    }
}

static void size_calls(void)
{
    oam_size(true);
    if ((ppu_get_ctrl() & PPU_CTRL_SPR_8X16) == 0) {
        test_fail(4);
    }
    oam_size(false);
    if ((ppu_get_ctrl() & PPU_CTRL_SPR_8X16) != 0) {
        test_fail(4);
    }
}

static void full_frame(void)
{
    uint8 i;

    ppu_on();
    for (i = 0; i < SINGLES; ++i) {
        if (i & 1) {
            oam_spr_x = single_x(i);
            oam_spr_y = single_y(i);
            oam_spr_tile = single_tile(i);
            oam_spr_fast(single_attr(i));
        } else {
            oam_spr(single_x(i), single_y(i), single_tile(i), single_attr(i));
        }
        put(i * ENTRY, single_x(i), single_y(i), single_tile(i), single_attr(i));
    }
    if (oam_get() != SINGLES * ENTRY) {
        test_fail(5);
    }
    oam_meta_spr(META1_X, META1_Y, META1);
    put_meta(SINGLES * ENTRY, META1_X, META1_Y, META1);
    if (oam_get() != 0) {
        test_fail(6);
    }
    show_and_check(7, 8);
}

static void partial_frame(void)
{
    uint16 i;

    ppu_on();
    oam_size(true);
    oam_set(SET_INDEX);
    if (oam_get() != SET_CURSOR) {
        test_fail(9);
    }
    oam_spr(LONE_X, LONE_Y, LONE_TILE, LONE_ATTR);
    put(SET_CURSOR, LONE_X, LONE_Y, LONE_TILE, LONE_ATTR);
    oam_meta_spr(META2_X, META2_Y, META2);
    put_meta(SET_CURSOR + ENTRY, META2_X, META2_Y, META2);
    if (oam_get() != FRAME2_END) {
        test_fail(10);
    }
    oam_hide_rest();
    if (oam_get() != FRAME2_END) {
        test_fail(11);
    }
    for (i = FRAME2_END; i < OAM_BYTES; i += ENTRY) {
        want[i + FIELD_Y] = HIDDEN_Y;
    }
    show_and_check(12, 13);
    if ((ppu_get_ctrl() & PPU_CTRL_SPR_8X16) == 0) {
        test_fail(14);
    }
    oam_size(false);
}

int main(void)
{
    cursor_calls();
    size_calls();
    full_frame();
    partial_frame();
    test_pass();
    return 0;
}
