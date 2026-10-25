.include "mmc3.inc"

.segment "CODE"
_mmc3_irq_next:
    sec
    sbc #1
    bcc last
    sta REG_LATCH
    sta REG_RELOAD
    rts
last:
    sta REG_DISABLE
    rts
