.include "mmc3.inc"
.import mmc3__irq_armed

.segment "CODE"
_mmc3_irq_off:
    lda #0
    sta mmc3__irq_armed
    sta REG_DISABLE
    rts
