NES_LIBRARY = 1
.include "nes/irq.inc"
.export irq__entry, irq__core_2

.segment "IRQ_CORE_1"
irq__entry:
    pha
    txa
    pha
    tya
    pha

.segment "IRQ_CORE_2"
irq__core_2:
    pla
    tay
    pla
    tax
    pla
    rti

.segment "CODE"
.proc _irq_on
    cli
    rts
.endproc

.proc _irq_off
    sei
    rts
.endproc
