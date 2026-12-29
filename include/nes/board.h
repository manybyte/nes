#ifndef NES_BOARD_H
#define NES_BOARD_H
#include <nes/sys.h>

#define BOARD_DATA_WINDOW 0x01
#define BOARD_IRQ         0x02
#define BOARD_MIRROR      0x04
#define BOARD_DPCM        0x08
#define BOARD_BATTERY     0x10
#define BOARD_CHR_SWITCH  0x20

/* Linked only when referenced. PRG window starts at $8000 (0 KB = fixed).
   Independent data starts at $A000, otherwise aliases PRG. CHR units
   are 8 KB. RAM shifts encode zero or 64 << shift bytes as in NES 2.0.
   Battery describes the header flag, not proof of writable memory. */
typedef struct {
    uint16 mapper, prg_banks_16k, chr_banks_8k;
    uint8 submapper, flags, window_kb, wram_shift, chr_ram_shift;
} board_info;
extern const board_info nes_board;

#endif
