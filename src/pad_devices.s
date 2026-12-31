NES_LIBRARY = 1
.include "nes/pad.inc"
.importzp tmp1, tmp2, tmp3, tmp4, ptr1, ptr2

.segment "CODE"
.proc _pad_zapper
    cmp #2
    bcs invalid
    tax
    lda PAD_PORT1,x
    and #PAD_ZAPPER_LIGHT | PAD_ZAPPER_TRIGGER
    eor #PAD_ZAPPER_LIGHT       ; sensor is active low
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
.endproc

; Shift D0 of both ports together, first button in the high bit.
.macro read_pair first, second
    .local loop
    ldx #8
loop:
    lda PAD_PORT1
    lsr a
    rol first
    lda PAD_PORT2
    lsr a
    rol second
    dex
    bne loop
.endmacro

.proc _pad_four_score
    sta ptr1
    stx ptr1+1
    lda #1
    sta PAD_PORT1
    lda #0
    sta PAD_PORT1
    read_pair tmp1, tmp2
    read_pair tmp3, tmp4
    read_pair ptr2, ptr2+1
    lda ptr2
    cmp #$10
    bne missing
    lda ptr2+1
    cmp #$20
    bne missing
    ldy #0
    lda tmp1
    sta (ptr1),y
    iny
    lda tmp2
    sta (ptr1),y
    iny
    lda tmp3
    sta (ptr1),y
    iny
    lda tmp4
    sta (ptr1),y
    lda #1
    rts
missing:
    lda #0
    rts
.endproc
