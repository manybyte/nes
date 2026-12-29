.include "../startup.inc"
.import nmi__entry, irq__entry, NES_SUBMAPPER, __NES_BATTERY__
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

    cartridge_header __NES_BATTERY__, NES_SUBMAPPER
    board_layout 2, .bank(sys__reset) + 1, 16, BOARD_DPCM
