#include <nes/bank.h>
#include <nes/board.h>
#include <nes/mapper_mmc2.h>
#include <nes/nmi.h>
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
    hooked = prg0 == 0x80;
}

static uint8 run(void)
{
    uint8 i;
    CHECK(1, nes_board.mapper == 9 && nes_board.window_kb == 8 &&
             nes_board.prg_banks_16k == 8 && nes_board.chr_banks_8k == 16 &&
             !nes_board.wram_shift && !nes_board.chr_ram_shift);
    CHECK(2, nes_board.flags == (BOARD_MIRROR | BOARD_DPCM | BOARD_CHR_SWITCH));
    CHECK(3, bank_prg_get() == 0 && bank_data_get() == 0 && prg0 == 0x80);
    bank_prg(2);
    CHECK(4, prg2 == 0x82 && bank_data_get() == 2);
    bank_data(3);
    CHECK(5, prg3 == 0x83 && bank_prg_get() == 3);
    bank_prg(16);
    CHECK(6, bank_prg_get() == 3 && !bank_can_push(16));
    CHECK(7, bank_can_push(1));
    bank_push(1);
    CHECK(8, prg1 == 0x81 && bank_prg_get() == 1);
    bank_pop();
    CHECK(9, prg3 == 0x83 && bank_data_get() == 3);
    bank_prg(0);
    bank_call(2, far_target);
    CHECK(10, called == 2 && bank_prg_get() == 0 && prg0 == 0x80);
    bank_prg(2);
    nmi_set_hook(nmi_hook);
    nmi_wait();
    nmi_set_hook(0);
    CHECK(11, hooked && bank_prg_get() == 2 && prg2 == 0x82);

    for (i = 0; i < 16; ++i) {
        bank_chr(i);
        CHECK(12, bank_chr_get() == i && read_vram(0) == 0x40 + 2 * i &&
                  read_vram(0x1fff) == 0x41 + 2 * i);
    }
    bank_chr(16);
    CHECK(13, bank_chr_get() == 15 && read_vram(0) == 0x5e);

    bank_chr(0);
    MMC2_CHR_LOW_FD = 2;
    MMC2_CHR_LOW_FE = 3;
    MMC2_CHR_HIGH_FD = 4;
    MMC2_CHR_HIGH_FE = 5;
    read_vram(0x0fe8);
    read_vram(0x1fe8);
    /* Test independent latch bank selection here. Studio's core fixture
       also verifies exact trigger addresses and the pre-latch read byte. */
    CHECK(14, read_vram(0) == 0x43 && read_vram(0x1000) == 0x45);
    read_vram(0x0fd8);
    CHECK(15, read_vram(0) == 0x42);
    read_vram(0x0fe8);
    CHECK(17, read_vram(0) == 0x43);
    read_vram(0x1fdb);
    CHECK(18, read_vram(0x1000) == 0x44);
    read_vram(0x1fef);
    CHECK(19, read_vram(0x1000) == 0x45);

    bank_mirror(BANK_MIRROR_H);
    vram_addr(0x2000);
    vram_put(0x51);
    CHECK(20, read_vram(0x2400) == 0x51 && bank_mirror_get() == BANK_MIRROR_H);
    bank_mirror(BANK_MIRROR_V);
    CHECK(21, read_vram(0x2800) == 0x51);
    bank_mirror(BANK_MIRROR_HIGH);
    CHECK(22, bank_mirror_get() == BANK_MIRROR_V);
    return 0x50;
}

int main(void)
{
    result = run();
    for (;;) {}
}
