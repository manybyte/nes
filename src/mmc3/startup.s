.include "../startup.inc"
.include "mmc3.inc"
.import nmi__entry, irq__entry
.export sys__reset

.segment "RESET"
sys__reset:
    sei
    cld
    ldx #$FF
    txs
    lda #0
    sta REG_SELECT
    sta REG_DISABLE
    jmp startup__core_1

.segment "VECTORS"
    .addr nmi__entry, sys__reset, irq__entry

    cartridge_header_saves
