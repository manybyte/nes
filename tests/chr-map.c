#include <nes/chr.h>
#include <nes/ppu.h>
#include <nes/vram.h>
#include <nes/nmi.h>
#include <nes/oam.h>

#if TEST_MAPPER == 1
#include <nes/mapper_mmc1.h>
#elif TEST_MAPPER == 4
#include <nes/mapper_mmc3.h>
#elif TEST_MAPPER == 5
#include <nes/mapper_mmc5.h>
#endif

#if TEST_MAPPER == 30 || TEST_MAPPER == 28
void chr_expr_map(void);
void chr_expr_frame(void);
#elif TEST_MAPPER == 4 || TEST_MAPPER == 5
void chr_expr_map(void);
void chr_expr_pair(void);
#elif TEST_MAPPER == 9 || TEST_MAPPER == 10
void chr_expr_latch(void);
#endif

volatile uint8 result;
static uint8 marker[2];
#define CHECK(n, condition) do { if (!(condition)) return n; } while (0)

static bool page(uint16 address, uint16 index)
{
    vram_addr(address);
    vram_read(marker, 2);
    return marker[0] == (uint8)index && marker[1] == (uint8)(index >> 8);
}

#if !CHR_ROM
static void write_page(uint16 address, uint16 index)
{
    vram_addr(address);
    vram_put((uint8)index);
    vram_put((uint8)(index >> 8));
}
#endif

#ifdef BIG_MMC1
#pragma code-name(push, "PRG20")
#pragma wrapped-call(push, bank_far, bank)
static bool high_half(void);
#pragma wrapped-call(pop)
static bool high_half(void)
{
    return bank_prg_get() == 20 && chr_map_4k(0, 1) && bank_prg_get() == 20;
}
#pragma code-name(pop)
#endif

static uint8 run(void)
{
    uint8 bank;

    CHECK(1, chr_map_8k(0) && chr_get_8k() == 0);
    CHECK(2, !chr_map_8k(BANKS_8K) && !chr_map_8k(256) && chr_get_8k() == 0);
#if !CHR_ROM
    for (bank = 0; bank < BANKS_8K; ++bank) {
        CHECK(3, chr_map_8k(bank));
        write_page(0, (uint16)bank * 8);
        write_page(0x1c00, (uint16)bank * 8 + 7);
    }
#else
    bank = 0;
#endif
    CHECK(4, chr_map_8k(BANKS_8K - 1) && chr_get_8k() == BANKS_8K - 1);
    CHECK(5, page(0, (uint16)(BANKS_8K - 1) * 8) &&
             page(0x1c00, (uint16)(BANKS_8K - 1) * 8 + 7));
    CHECK(6, chr_map_8k(0) && page(0, 0) && page(0x1c00, 7));

#if TEST_MAPPER == 1
    CHECK(7, !chr_map_4k(2, 0) && !chr_map_4k(0, BANKS_8K * 2));
    CHECK(8, chr_map_4k(0, 1) && chr_get_8k() == CHR_BANK_UNKNOWN);
#if CHR_ROM
    CHECK(9, page(0, 4) && page(0x1000, 4));
    CHECK(10, chr_map_4k(0, 2) && chr_map_4k(1, 3));
    CHECK(11, chr_get_8k() == 1 && page(0, 8) && page(0x1000, 12));
#endif
    mmc1_control(MMC1_PRG_FIX_LAST | MMC1_MIRROR_V | MMC1_CHR_8K);
    CHECK(12, !chr_map_4k(0, 0));
    CHECK(13, chr_map_8k(0) && chr_get_8k() == 0);
    CHECK(14, page(0, 0) && page(0x1c00, 7));
    mmc1_control(MMC1_PRG_FIX_LAST | MMC1_MIRROR_V | MMC1_CHR_4K);
    CHECK(15, chr_map_4k(0, 0) && chr_map_4k(1, 1) && chr_get_8k() == 0);
#ifdef BIG_MMC1
    CHECK(16, high_half() && bank_prg_get() == 0);
#endif
#elif TEST_MAPPER == 4
    mmc3_chr(0, 1);
    mmc3_chr(1, 3);
    CHECK(25, mmc3_chr_get(0) == 1 && mmc3_chr_get(1) == 3 && chr_get_8k() == 0 && page(0, 0));
    mmc3_chr(2, 5);
    CHECK(26, chr_get_8k() == CHR_BANK_UNKNOWN);
    chr_expr_map();
    CHECK(27, mmc3_chr_get(2) == 3);
    chr_expr_pair();
    CHECK(28, mmc3_chr_get(2) == 2 && mmc3_chr_get(3) == 3);
#if CHR_ROM
    CHECK(29, page(0x1000, 2) && page(0x1400, 3));
#endif
    CHECK(30, chr_map_8k(0));
    CHECK(7, !chr_map_1k(0, 1) && !chr_map_1k(8, 0) && !chr_map_1k(4, BANKS_8K * 8));
    CHECK(8, chr_map_1k(4, 3) && mmc3_chr_get(2) == 3 && chr_get_8k() == CHR_BANK_UNKNOWN);
#if CHR_ROM
    CHECK(9, page(0x1000, 3) && page(0x1400, 5));
#endif
    mmc3_chr_invert(true);
    CHECK(10, !chr_map_1k(4, 0) && chr_map_1k(0, 2) && mmc3_chr_get(2) == 2);
    CHECK(11, chr_map_2k(1, 1) && mmc3_chr_get(4) == 2 && mmc3_chr_get(5) == 3);
    CHECK(12, chr_map_2k(2, 3) && mmc3_chr_get(0) == 6);
#if CHR_ROM
    CHECK(13, page(0x0800, 2) && page(0x0c00, 3) && page(0x1000, 6));
#endif
    CHECK(14, chr_map_4k(0, 0) && chr_map_4k(1, 1) && chr_get_8k() == 0);
    CHECK(15, mmc3_chr_get(2) == 0 && mmc3_chr_get(0) == 4 && mmc3_chr_get(1) == 6);
    CHECK(16, !chr_map_4k(2, 0) && !chr_map_2k(4, 0));
    mmc3_chr_invert(false);
    CHECK(17, chr_map_8k(0) && chr_get_8k() == 0);
#if CHR_ROM
    CHECK(18, chr_map_4k(0, 2));
    CHECK(19, chr_map_4k(1, 3));
    CHECK(20, chr_get_8k() == 1);
    CHECK(21, page(0, 8));
    CHECK(22, page(0x1c00, 15));
    CHECK(23, chr_map_1k(4, BANKS_8K * 8 - 1) &&
              page(0x1000, BANKS_8K * 8 - 1));
    CHECK(24, !chr_map_1k(4, BANKS_8K * 8));
#endif
#elif TEST_MAPPER == 9 || TEST_MAPPER == 10
    chr_expr_latch();
    vram_addr(0x1fd8);
    vram_read(marker, 2);
    CHECK(14, page(0x1000, 12) && page(0, 0));
    CHECK(15, chr_map_8k(0));
    CHECK(7, chr_map_4k(0, 3) && chr_get_8k() == CHR_BANK_UNKNOWN);
    CHECK(8, page(0, 12) && page(0x1000, 4));
    CHECK(9, chr_map_4k_latch(0, 2) && chr_map_4k_latch(1, 3));
    vram_addr(0x0fd8);
    vram_read(marker, 2);
    CHECK(10, page(0, 8));
    vram_addr(0x0fe8);
    vram_read(marker, 2);
    CHECK(11, page(0, 12));
    CHECK(12, !chr_map_4k_latch(4, 0) && !chr_map_4k(2, 0) &&
              !chr_map_4k(0, BANKS_8K * 2));
    CHECK(13, chr_map_8k(0) && chr_get_8k() == 0 && page(0, 0));
#elif TEST_MAPPER == 5
    chr_expr_map();
    CHECK(25, page(0, 3));
    chr_expr_pair();
    CHECK(26, page(0x1000, 4) && page(0x1400, 5));
    CHECK(27, chr_map_8k(0));
    /* The legacy whole selector resets mode and both role maps. */
    CHECK(7, !chr_map_1k(0, 1) && !mmc5_chr_mode(4));
    CHECK(8, mmc5_chr_mode(CHR_MODE_4K) && chr_map_4k(0, 3) &&
             chr_map_4k(1, 5) && page(0, 12) && page(0x1000, 20));
    CHECK(9, chr_get_8k() == CHR_BANK_UNKNOWN && !chr_map_2k(0, 0));
    CHECK(10, mmc5_chr_mode(CHR_MODE_2K) && chr_map_2k(2, 9) && page(0x1000, 18));
    CHECK(11, mmc5_chr_mode(CHR_MODE_1K) && chr_map_1k(7, BANKS_8K * 8 - 1) &&
              page(0x1c00, BANKS_8K * 8 - 1));
    CHECK(12, !chr_map_1k(8, 0) && !chr_map_1k(0, BANKS_8K * 8) &&
              !chr_map_bg_1k(0, 1) && !chr_map_sprite_1k(0, 1));
    ppu_set_ctrl(PPU_CTRL_SPR_8X16);
    PPU_CTRL = PPU_CTRL_NMI | PPU_CTRL_SPR_8X16;
    CHECK(13, chr_map_sprite_1k(0, BANKS_8K * 8 - 2) &&
              page(0, BANKS_8K * 8 - 2));
    CHECK(14, chr_map_bg_1k(0, BANKS_8K * 8 - 3) &&
              page(0, BANKS_8K * 8 - 3) && page(0x1000, BANKS_8K * 8 - 3));
    CHECK(15, !chr_map_bg_1k(4, 0) && !chr_map_bg_2k(0, 0));
    CHECK(16, mmc5_chr_mode(CHR_MODE_2K) && chr_map_bg_2k(1, 4) &&
              page(0x0800, 8) && page(0x1800, 8));
    CHECK(23, chr_map_sprite_2k(3, 5) && page(0x1800, 10));
    CHECK(17, mmc5_chr_mode(CHR_MODE_4K) && chr_map_bg_4k(0, 3) && page(0, 12));
    CHECK(24, chr_map_sprite_4k(1, 5) && page(0x1000, 20));
    CHECK(18, chr_map_8k(0) && chr_map_bg_8k(1) && page(0, 8));
    CHECK(19, chr_map_sprite_8k(2) && page(0, 16) &&
              chr_get_8k() == CHR_BANK_UNKNOWN);
    CHECK(20, chr_map_8k(0) && chr_get_8k() == 0);
    /* Independent 8x16 sprite and background fetches, checked by runner. */
    CHECK(21, mmc5_chr_mode(CHR_MODE_1K));
    CHECK(22, chr_map_sprite_1k(0, 1) && chr_map_bg_1k(0, 2));
    vram_addr(0x2000);
    vram_fill(0, 1024);
    vram_addr(0x3f00);
    vram_put(0x0f);
    vram_put(0x00);
    vram_put(0x16);
    vram_addr(0x3f11);
    vram_put(0x2b);
    oam_clear();
    oam_spr(40, 39, 0, 0);
    ppu_on();
    nmi_wait();
#elif TEST_MAPPER == 30 || TEST_MAPPER == 28
    chr_expr_map();
    CHECK(9, chr_get_8k() == 2 && page(0, 16));
    CHECK(7, chr_frame_8k(1) && !chr_frame_8k(BANKS_8K));
    nmi_wait();
    CHECK(8, chr_get_8k() == 1 && page(0, 8));
    chr_expr_frame();
    nmi_wait();
    CHECK(10, chr_get_8k() == 2 && page(0, 16));
#endif
    return 0x50;
}

void main(void)
{
    result = run();
    while (1) {}
}
