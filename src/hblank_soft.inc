.import raster__program
.importzp ptr1
.export raster__backend_set, _raster_run, _raster_stop, _raster_marker
.segment "CODE"
raster__backend_set:
    lda #1
    ldx #0
    rts
_raster_run:
    lda $4015
    and #$10
    bne invalid
    lda raster__program
    ldx raster__program+1
    sta ptr1
    stx ptr1+1
    ora ptr1+1
    beq invalid
    ldy #0
    lda (ptr1),y
    pha
    iny
    lda (ptr1),y
    sta ptr1+1
    pla
    sta ptr1
    jmp (ptr1)
_raster_stop:
    lda #0
    sta raster__program
    sta raster__program+1
invalid:
    lda #0
    tax
    rts
_raster_marker:
    lda raster__program
    ldx raster__program+1
    sta ptr1
    stx ptr1+1
    ora ptr1+1
    beq no_marker
    ldy #5
    lda (ptr1),y
    tax
    iny
    lda (ptr1),y
    rts
no_marker:
    lda #$FF
    tax
    rts
