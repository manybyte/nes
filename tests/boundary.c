#include <nes/bank.h>
#include <nes/board.h>
#include <nes/oam.h>
#include <nes/vram.h>
#ifdef MMC1_HORIZONTAL
#include <nes/mapper_mmc1.h>
#endif
#ifdef M30
#include <nes/mapper_m30.h>
#pragma rodata-name(push, "PRG0")
const uint8 occupied[2] = { 0xff, 0x12 };
#pragma rodata-name(pop)
#endif

/* Inspect _result using the .lbl file. 0 = running, $50 = pass. */
volatile uint8 result;
static uint8 meta[257];
static uint8 colors[2];
#define CHECK(n, cond) do { if (!(cond)) return n; } while (0)

static uint8 run(void)
{
    uint8 i;
    oam_clear();
    CHECK(1, !oam_full() && !oam_get());
    for (i = 0; i < 63; ++i) oam_spr(8, 30, i, 0);
    CHECK(2, !oam_full() && oam_get() == 252);
    oam_spr_tile = 63;
    oam_spr_fast(0);
    oam_hide_rest();
    oam_spr(8, 99, 64, 0);
    oam_spr_fast(0);
    CHECK(3, oam_full() && !oam_get() && OAM_BUF[0].y == 30 &&
             !OAM_BUF[0].tile && OAM_BUF[63].tile == 63);
    oam_set(0);
    meta[256] = 0x80;
    oam_meta_spr(1, 2, meta);
    oam_hide_rest();
    CHECK(4, oam_full() && OAM_BUF[63].y == 2);
    oam_clear();
    CHECK(5, !oam_full() && OAM_BUF[0].y == 255);
    vram_inc(false);
    vram_addr(0x3f01);
    vram_put(0x12);
    vram_put(0x23);
    vram_addr(0x3f01);
    vram_read(colors, 0);
    vram_read_raw(colors, 2);
    CHECK(6, (colors[0] & 63) == 0x12 && (colors[1] & 63) == 0x23);
    vram_addr(0x2000);
    vram_put(0x55);
    vram_addr(0x2000);
    vram_read(colors, 1);
    CHECK(7, colors[0] == 0x55);

    if (nes_board.window_kb == 32) return 0x50; /* AxROM cannot switch here */
#ifdef NROM128
    CHECK(21, nes_board.prg_banks_16k == 1 && !nes_board.mapper);
    CHECK(22, *(volatile uint16 *)0xbffc == *(volatile uint16 *)0xfffc);
#endif
    if (!nes_board.window_kb) {
        CHECK(8, bank_can_push(0) && !bank_can_push(1));
        BANK_PRG_FIXED(1);
        CHECK(9, !bank_prg_get());
        return 0x50;
    }
    BANK_PRG_FIXED(1);
    CHECK(10, bank_prg_get() == 1);
    bank_data(1);
    bank_pop();
    CHECK(11, bank_data_get() == 1 && !bank_can_push(255));
    bank_push(255);
    for (i = 0; i < BANK_STACK_DEPTH; ++i) {
        CHECK(12, bank_can_push(2));
        bank_push(2);
    }
    CHECK(13, !bank_can_push(3));
    bank_push(3);
    CHECK(14, bank_data_get() == 2);
    for (i = 0; i < BANK_STACK_DEPTH; ++i) bank_pop();
    CHECK(15, bank_data_get() == 1);
#ifdef MMC1_HORIZONTAL
    CHECK(16, bank_mirror_get() == BANK_MIRROR_H);
    bank_mirror(BANK_MIRROR_V);
    mmc1_reset();
    CHECK(17, bank_mirror_get() == BANK_MIRROR_H);
#endif
#ifdef M30
    CHECK(18, !m30_flash_erase(31, 0x8000));
    CHECK(19, !m30_flash_write(1, 0xbfff, colors, 2));
    CHECK(20, !m30_flash_write(1, 0x8000, colors, 0xffff));
    CHECK(23, !m30_flash_write(1, 0x8fff, colors, 2));
    CHECK(24, !m30_flash_write(0, (uint16)occupied, colors, 2));
    CHECK(25, bank_prg_get() == 1);
    bank_prg(0);
    CHECK(26, *(volatile uint8 *)occupied == 0xff);
#endif
    return 0x50;
}

int main(void)
{
    result = run();
    for (;;) {}
}
