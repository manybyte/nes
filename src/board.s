NES_LIBRARY = 1
.include "nes/board.inc"
.import NES_MAPPER, NES_PRG_BANKS, NES_CHR_BANKS, NES_WRAM_SHIFT, NES_CHR_RAM_SHIFT
.import board__submapper, board__flags, board__window, board__battery

.segment "RODATA"
_nes_board:
    .word NES_MAPPER, NES_PRG_BANKS, NES_CHR_BANKS
    .byte <board__submapper, <(board__flags | (board__battery * BOARD_BATTERY))
    .byte <board__window, <NES_WRAM_SHIFT, <((NES_CHR_BANKS = 0) * NES_CHR_RAM_SHIFT)
.assert * - _nes_board = .sizeof(board_info), error, "board_info size mismatch"
