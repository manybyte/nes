#include <nes/bank.h>
#include <nes/board.h>
#include <nes/nmi.h>
#include <nes/vram.h>

volatile uint8 result;
extern const volatile uint8 fixed_marker;

static bool mapped(uint8 bank)
{
    uint8 low, high;
    vram_addr(0);
    vram_read(&low, 1);
    vram_addr(0x1fff);
    vram_read(&high, 1);
    return fixed_marker == 0x5a && bank_chr_get() == bank &&
           low == 0x40 + bank && high == 0xa0 + bank;
}

static uint8 run(void)
{
    uint8 i;
    if (nes_board.mapper != 3 || nes_board.submapper != 2 ||
        nes_board.window_kb || nes_board.prg_banks_16k != 2 ||
        nes_board.chr_banks_8k != 4 || nes_board.chr_ram_shift ||
        nes_board.flags != (BOARD_CHR_SWITCH | BOARD_DPCM)) return 1;
    if (!mapped(0)) return 2;
    for (i = 1; i < 4; ++i) {
        bank_chr(i);
        nmi_wait();
        if (!mapped(i)) return 2 + i;
    }
    bank_chr(4);
    if (!mapped(3)) return 6;
    bank_chr(255);
    if (!mapped(3)) return 7;
    BANK_PRG_FIXED(1);
    bank_data(1);
    if (bank_prg_get() || bank_data_get() || !mapped(3)) return 8;
    bank_chr(0);
    if (!mapped(0)) return 9;
    return 0x50;
}

int main(void)
{
    result = run();
    for (;;) {}
}
