.include "../startup.inc"
.import nmi__entry, irq__entry
.export sys__reset

.segment "RESET"
sys__reset:
    sei
    cld
    ldx #$FF
    txs
    jmp startup__core_1

.segment "VECTORS"
    .addr nmi__entry, sys__reset, irq__entry

    cartridge_header_saves
    board_layout 30, .bank(sys__reset) + 1, 16, BOARD_DPCM | BOARD_CHR_SWITCH | (BOARD_MIRROR * (NES_MIRRORING = 2))
