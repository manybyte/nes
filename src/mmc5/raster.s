.include "mmc5.inc"
.include "nes/raster.inc"
.forceimport mmc5__irq_ack
.export _mmc5_irq_at := _raster_at
.export _mmc5_irq_next := _raster_next
.export _mmc5_irq_off := _raster_off

.segment "BSS"
first:
    .res 1
current:
    .res 1
armed:
    .res 1

.segment "NMI_MAP"
    lda armed
    beq disarmed
    lda first
    sta current
    sta MMC5_IRQ_SCANLINE
    lda #$80
    sta MMC5_IRQ_STATUS
disarmed:

.segment "CODE"
_raster_at:
    beq invalid                 ; MMC5 cannot trigger on scanline zero
    cmp #240
    bcs invalid
    sta first
    lda #1
    sta armed
    bne accepted

_raster_next:
    cmp #240
    bcs invalid
    cmp #0
    beq last
    clc
    adc current                 ; relative delay from the last absolute target
    bcs invalid
    cmp #240
    bcs invalid
    sta current
    sta MMC5_IRQ_SCANLINE
    bne accepted
last:
    lda #0
    sta MMC5_IRQ_STATUS
    jmp accepted

_raster_off:
    lda #0
    sta armed
    sta MMC5_IRQ_STATUS
accepted:
    lda #1
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
