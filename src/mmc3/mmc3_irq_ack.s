.include "mmc3.inc"
.export mmc3__irq_ack

.segment "IRQ_LIB"
mmc3__irq_ack:
    acknowledge

.segment "CODE"
_mmc3_irq_ack:
    acknowledge
    rts
