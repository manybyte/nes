.ifndef NES_BOARD_INC
NES_BOARD_INC = 1
.include "nes/sys.inc"

BOARD_DATA_WINDOW = $01
BOARD_IRQ         = $02
BOARD_MIRROR      = $04
BOARD_DPCM        = $08
BOARD_BATTERY     = $10
BOARD_CHR_SWITCH  = $20

.struct board_info
    mapper        .word
    prg_banks_16k .word
    chr_banks_8k  .word
    submapper     .byte
    flags         .byte
    window_kb     .byte
    wram_shift    .byte
    chr_ram_shift .byte
.endstruct
.global _nes_board
.endif
