#include <nes/bank.h>
#include <nes/board.h>
#include <nes/mapper_mmc5.h>
#include <nes/nmi.h>
#include <nes/raster.h>
#include <nes/vram.h>

volatile uint8 result;
static volatile uint8 called, hooked;
extern const volatile uint8 prg0, prg1, prg2, prg3;

#define CHECK(n, cond) do { if (!(cond)) return n; } while (0)

static uint8 read_vram(uint16 addr)
{
    uint8 value;
    vram_addr(addr);
    vram_read(&value, 1);
    return value;
}

#pragma code-name(push, "PRG2")
static void far_target(void)
{
    called = bank_prg_get();
}
#pragma code-name(pop)

static void nmi_hook(void)
{
    bank_prg(0);
    bank_data(1);
    hooked = prg0 == 0x80 && prg1 == 0x81;
}

static uint8 run(void)
{
    uint8 i;
    CHECK(1, nes_board.mapper == 5 && nes_board.window_kb == 8 &&
             nes_board.chr_banks_8k == 16 && !nes_board.chr_ram_shift);
    CHECK(2, (nes_board.flags & (BOARD_MIRROR | BOARD_DPCM | BOARD_DATA_WINDOW |
             BOARD_IRQ | BOARD_CHR_SWITCH)) == (BOARD_MIRROR | BOARD_DPCM |
             BOARD_DATA_WINDOW | BOARD_IRQ | BOARD_CHR_SWITCH));
    CHECK(3, bank_prg_get() == 0 && bank_data_get() == 1 &&
             prg0 == 0x80 && prg1 == 0x81);
    bank_prg(2);
    bank_data(3);
    CHECK(4, prg2 == 0x82 && prg3 == 0x83);
    bank_prg(255);
    bank_data(255);
    CHECK(5, bank_prg_get() == 2 && bank_data_get() == 3);
    CHECK(6, bank_can_push(1) && !bank_can_push(255));
    bank_push(1);
    CHECK(7, prg1 == 0x81 && bank_prg_get() == 2);
    bank_pop();
    CHECK(8, prg3 == 0x83 && bank_data_get() == 3);
    bank_prg(0);
    bank_call(2, far_target);
    CHECK(9, called == 2 && bank_prg_get() == 0 && prg0 == 0x80);
    bank_prg(2);
    nmi_set_hook(nmi_hook);
    nmi_wait();
    nmi_set_hook(0);
    CHECK(10, hooked && prg2 == 0x82 && prg3 == 0x83);

    for (i = 0; i < 16; ++i) {
        bank_chr(i);
        CHECK(11, bank_chr_get() == i && read_vram(0) == 0x40 + i &&
                  read_vram(0x1fff) == 0xa0 + i);
    }
    bank_chr(16);
    CHECK(12, bank_chr_get() == 15 && read_vram(0) == 0x4f);
    bank_chr(255);
    CHECK(13, bank_chr_get() == 15);

    bank_mirror(BANK_MIRROR_H);
    vram_addr(0x2000);
    vram_put(0x51);
    CHECK(14, read_vram(0x2400) == 0x51 && bank_mirror_get() == BANK_MIRROR_H);
    bank_mirror(BANK_MIRROR_V);
    CHECK(15, read_vram(0x2800) == 0x51);
    bank_mirror(BANK_MIRROR_HIGH);
    vram_addr(0x2000);
    vram_put(0x57);
    CHECK(16, read_vram(0x2c00) == 0x57);
    bank_mirror(BANK_MIRROR_FOUR);
    CHECK(17, bank_mirror_get() == BANK_MIRROR_HIGH);

    MMC5_EXRAM_MODE = 2;
    MMC5_EXRAM[0] = 0x59;
    CHECK(18, MMC5_EXRAM[0] == 0x59);
    MMC5_MULTIPLICAND = 0xff;
    MMC5_MULTIPLIER = 0xff;
    CHECK(19, MMC5_MULTIPLICAND == 1 && MMC5_MULTIPLIER == 0xfe);
    CHECK(20, !raster_at(0) && !raster_at(240));
    return 0x50;
}

int main(void)
{
    result = run();
    for (;;) {}
}
