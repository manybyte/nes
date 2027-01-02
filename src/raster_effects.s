NES_LIBRARY = 1
.include "nes/sys.inc"
.importzp ptr1
.export _raster_set, raster__program
.import raster__backend_set, _raster_stop

.segment "BSS"
raster__program: .res 2

.segment "CODE"
.proc _raster_set
    php
    sei
    pha
    txa
    pha
    jsr _raster_stop
    pla
    tax
    pla
    sta ptr1
    stx ptr1+1
    ora ptr1+1
    beq invalid
    lda $4015
    and #$10
    bne invalid
    jsr _sys_region
    ldy #4
    cmp (ptr1),y
    bne invalid
    lda ptr1
    sta raster__program
    lda ptr1+1
    sta raster__program+1
    jsr raster__backend_set
    plp
    rts
invalid:
    lda #0
    tax
    plp
    rts
.endproc
