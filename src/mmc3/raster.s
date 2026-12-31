.include "mmc3.inc"
.include "nes/raster.inc"

.segment "CODE"
_raster_at:
    cmp #240
    bcs invalid
    jsr _mmc3_irq_at
    jmp accepted
_raster_next:
    cmp #240
    bcs invalid
    jsr _mmc3_irq_next
    jmp accepted
_raster_off:
    jsr _mmc3_irq_off
accepted:
    lda #1
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
