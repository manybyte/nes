.include "../startup.inc"
.import nmi__entry, irq__entry, __NES_BATTERY__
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

    cartridge_header __NES_BATTERY__, 0
    board_layout 0, .bank(sys__reset) + 1, 0, BOARD_DPCM
