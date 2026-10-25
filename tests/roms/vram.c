#include <nes/nmi.h>
#include <nes/ppu.h>
#include <nes/pal.h>
#include <nes/vram.h>
#include <nes/vbuf.h>
#include "test.h"

#define MARK 0xFE
#define NT0 0x2000
#define NT_BYTES 1024
#define CHUNK 64
#define PALETTE 0x3F00
#define PAL_BYTES 32
#define PAL_HALF 16
#define BG COLORS
#define SPR (COLORS + PAL_HALF)
#define COLOR_BITS 0x3F
#define DIM 2
#define PLAIN 4
#define BRIGHT 6
#define WHITE_OUT 8
#define WHITE 0x30
#define BLACK 0x0F
#define ACROSS 1
#define DOWN 32
#define HEAD 5
#define NO_DATA 0

#define PUT_AT PPU_NT_ADDR(0, 5, 0)
#define H_AT PPU_NT_ADDR(0, 2, 2)
#define V_AT PPU_NT_ADDR(0, 4, 4)
#define F_AT PPU_NT_ADDR(0, 10, 22)
#define H2_AT PPU_NT_ADDR(0, 20, 2)
#define V2_AT PPU_NT_ADDR(0, 28, 12)
#define F2_AT PPU_NT_ADDR(0, 0, 20)
#define BIG_AT PPU_NT_ADDR(0, 0, 26)

#define H_LEN 8
#define V_LEN 10
#define F_LEN 40
#define V2_LEN 6
#define F2_LEN 20
#define F_VAL 0x60
#define F2_VAL 0x61
#define BIG_VAL 0x62
#define BIG_LEN (VBUF_SIZE - (H_LEN + HEAD) - (V2_LEN + HEAD) - (F2_LEN + HEAD) - HEAD)

static const uint8 PACKED[] = {
    MARK,
    0x10, MARK, 255,
    0x11, 0x12, 0x13, MARK, 3,
    0x14, MARK, 254,
    0x15, MARK, 255,
    0x16, MARK, 186,
    0x00, MARK, 63,
    MARK, 0
};

static const uint16 RUN_END[] = { 256, 257, 258, 262, 517, 773, 960, 1024 };
static const uint8 RUN_VALUE[] = { 0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x00 };

static const uint8 H_DATA[H_LEN] = { 0x40, 0x41, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47 };
static const uint8 H2_DATA[H_LEN] = { 0x48, 0x49, 0x4A, 0x4B, 0x4C, 0x4D, 0x4E, 0x4F };
static const uint8 V_DATA[V_LEN] = { 0x50, 0x51, 0x52, 0x53, 0x54, 0x55, 0x56, 0x57, 0x58, 0x59 };
static const uint8 V2_DATA[V2_LEN] = { 0x5A, 0x5B, 0x5C, 0x5D, 0x5E, 0x5F };

static const uint8 COLORS[PAL_BYTES] = {
    0x0F, 0x01, 0x11, 0x21, 0x0F, 0x30, 0x2C, 0x0D,
    0x0F, 0x02, 0x12, 0x22, 0x0F, 0x3A, 0x1B, 0x2D,
    0x0F, 0x16, 0x26, 0x36, 0x0F, 0x17, 0x27, 0x37,
    0x0F, 0x18, 0x28, 0x38, 0x0F, 0x19, 0x29, 0x39
};
static const uint8 BG_DIM[PAL_HALF] = {
    0x0F, 0x0F, 0x0F, 0x01, 0x0F, 0x10, 0x0C, 0x0F,
    0x0F, 0x0F, 0x0F, 0x02, 0x0F, 0x1A, 0x0F, 0x0F
};
static const uint8 SPR_DIM[PAL_HALF] = {
    0x0F, 0x0F, 0x06, 0x16, 0x0F, 0x0F, 0x07, 0x17,
    0x0F, 0x0F, 0x08, 0x18, 0x0F, 0x0F, 0x09, 0x19
};
static const uint8 BG_BRIGHT[PAL_HALF] = {
    0x10, 0x21, 0x31, 0x30, 0x10, 0x30, 0x30, 0x10,
    0x10, 0x22, 0x32, 0x30, 0x10, 0x30, 0x3B, 0x10
};
static const uint8 SPR_BRIGHT[PAL_HALF] = {
    0x10, 0x36, 0x30, 0x30, 0x10, 0x37, 0x30, 0x30,
    0x10, 0x38, 0x30, 0x30, 0x10, 0x39, 0x30, 0x30
};
static const uint8 ALL_WHITE[PAL_HALF] = {
    WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE,
    WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE, WHITE
};
static const uint8 ALL_BLACK[PAL_HALF] = {
    BLACK, BLACK, BLACK, BLACK, BLACK, BLACK, BLACK, BLACK,
    BLACK, BLACK, BLACK, BLACK, BLACK, BLACK, BLACK, BLACK
};

static uint8 chunk[CHUNK];

static uint8 base(uint16 offset)
{
    uint8 run = 0;

    while (offset >= RUN_END[run]) {
        ++run;
    }
    return RUN_VALUE[run];
}

static uint8 read_at(uint16 addr)
{
    uint8 value;

    vram_addr(addr);
    vram_read(&value, 1);
    return value;
}

static void expect_at(uint16 addr, uint8 want, uint8 code)
{
    if (read_at(addr) != want) {
        test_fail(code);
    }
}

static void expect_span(uint16 addr, uint8 step, const uint8 *data, uint8 fill, uint8 len, uint8 code)
{
    uint8 i;

    expect_at(addr - step, base(addr - step - NT0), code);
    for (i = 0; i < len; ++i) {
        expect_at(addr, data != NO_DATA ? data[i] : fill, code);
        addr += step;
    }
    expect_at(addr, base(addr - NT0), code);
}

static void expect_unpacked(void)
{
    uint16 at;
    uint8 i;

    for (at = 0; at < NT_BYTES; at += CHUNK) {
        vram_addr(NT0 + at);
        vram_read(chunk, CHUNK);
        for (i = 0; i < CHUNK; ++i) {
            if (chunk[i] != base(at + i)) {
                test_fail(4);
            }
        }
    }
}

static void expect_palette(const uint8 *bg, const uint8 *spr, uint8 code)
{
    uint8 i;
    uint8 want;

    vram_addr(PALETTE);
    for (i = 0; i < PAL_BYTES; ++i) {
        if (i < PAL_HALF) {
            want = bg[i];
        } else if ((i & 3) == 0) {
            want = bg[i - PAL_HALF];
        } else {
            want = spr[i - PAL_HALF];
        }
        if ((PPU_DATA & COLOR_BITS) != want) {
            test_fail(code);
        }
    }
}

static void flush_and_stop(void)
{
    nmi_wait();
    if (vbuf_free() != VBUF_SIZE) {
        test_fail(9);
    }
    ppu_off();
}

static void vram_calls(void)
{
    vram_inc(true);
    if ((ppu_get_ctrl() & PPU_CTRL_INC32) == 0) {
        test_fail(1);
    }
    vram_addr(PUT_AT);
    vram_put(0x21);
    vram_put(0x22);
    vram_put(0x23);
    vram_inc(false);
    vram_addr(PUT_AT + 1);
    vram_put(0x24);
    vram_addr(PUT_AT);
    vram_read(chunk, 2);
    if (chunk[0] != 0x21 || chunk[1] != 0x24) {
        test_fail(2);
    }
    if (read_at(PUT_AT + DOWN) != 0x22 || read_at(PUT_AT + DOWN * 2) != 0x23) {
        test_fail(2);
    }
    ppu_set_ctrl(PPU_CTRL_BG_1000);
    if (ppu_get_ctrl() != (PPU_CTRL_NMI | PPU_CTRL_BG_1000)) {
        test_fail(3);
    }
    ppu_set_ctrl(0);
    if (ppu_get_ctrl() != PPU_CTRL_NMI) {
        test_fail(3);
    }
}

static void pal_calls(void)
{
    uint8 i;

    pal_bg(BG);
    pal_spr(SPR);
    nmi_wait();
    expect_palette(BG, SPR, 5);
    pal_bright(DIM);
    nmi_wait();
    expect_palette(BG_DIM, SPR_DIM, 6);
    pal_clear();
    nmi_wait();
    expect_palette(ALL_BLACK, ALL_BLACK, 22);
    pal_spr(SPR);
    for (i = 0; i < PAL_HALF; ++i) {
        pal_col(i, BG[i]);
    }
    nmi_wait();
    expect_palette(BG_DIM, SPR_DIM, 23);
    pal_bright(BRIGHT);
    pal_clear();
    pal_all(COLORS);
    nmi_wait();
    expect_palette(BG_BRIGHT, SPR_BRIGHT, 24);
    pal_bright(WHITE_OUT);
    nmi_wait();
    expect_palette(ALL_WHITE, ALL_WHITE, 7);
    pal_bright(PLAIN);
    nmi_wait();
    expect_palette(BG, SPR, 7);
    pal_clear();
    nmi_wait();
    expect_palette(ALL_BLACK, ALL_BLACK, 8);
    for (i = 0; i < PAL_HALF; ++i) {
        pal_col(i, BG[i]);
    }
    pal_spr(SPR);
    nmi_wait();
    expect_palette(BG, SPR, 25);
}

static void vbuf_frames(void)
{
    ppu_on();
    vbuf_write(H_AT, H_DATA, H_LEN);
    if (vbuf_free() != VBUF_SIZE - HEAD - H_LEN) {
        test_fail(10);
    }
    flush_and_stop();
    expect_span(H_AT, ACROSS, H_DATA, 0, H_LEN, 11);

    ppu_on();
    vbuf_write_v(V_AT, V_DATA, V_LEN);
    flush_and_stop();
    expect_span(V_AT, DOWN, V_DATA, 0, V_LEN, 12);

    ppu_on();
    vbuf_fill(F_AT, F_VAL, F_LEN);
    flush_and_stop();
    expect_span(F_AT, ACROSS, NO_DATA, F_VAL, F_LEN, 13);

    ppu_on();
    vbuf_write(H2_AT, H2_DATA, 0);
    if (vbuf_free() != VBUF_SIZE) {
        test_fail(14);
    }
    vbuf_write(H2_AT, H2_DATA, H_LEN);
    vbuf_write_v(V2_AT, V2_DATA, V2_LEN);
    vbuf_fill(F2_AT, F2_VAL, F2_LEN);
    vbuf_fill(BIG_AT, BIG_VAL, BIG_LEN + 1);
    if (vbuf_free() != BIG_LEN + HEAD) {
        test_fail(15);
    }
    vbuf_fill(BIG_AT, BIG_VAL, BIG_LEN);
    if (vbuf_free() != 0) {
        test_fail(16);
    }
    flush_and_stop();
    expect_span(H2_AT, ACROSS, H2_DATA, 0, H_LEN, 17);
    expect_span(V2_AT, DOWN, V2_DATA, 0, V2_LEN, 18);
    expect_span(F2_AT, ACROSS, NO_DATA, F2_VAL, F2_LEN, 19);
    expect_span(BIG_AT, ACROSS, NO_DATA, BIG_VAL, BIG_LEN, 20);
    expect_span(H_AT, ACROSS, H_DATA, 0, H_LEN, 21);
    expect_span(V_AT, DOWN, V_DATA, 0, V_LEN, 21);
    expect_span(F_AT, ACROSS, NO_DATA, F_VAL, F_LEN, 21);
}

int main(void)
{
    vram_calls();
    vram_addr(NT0);
    vram_unrle(PACKED);
    expect_unpacked();
    pal_calls();
    vbuf_frames();
    test_pass();
    return 0;
}
