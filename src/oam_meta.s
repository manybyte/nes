NES_LIBRARY = 1
.include "nes/oam.inc"
.importzp c_sp, ptr1, tmp1, tmp2, oam__cursor, oam__full
.import incsp2
.forceimport oam__nmi_dma

ARG_X   = 1
END_TAG = $80

.segment "CODE"
_oam_meta_spr:
    ldy oam__full
    bne exit
    sta ptr1
    stx ptr1+1
    ldy #ARG_X
    lda (c_sp),y
    sta tmp1
    dey
    lda (c_sp),y
    sta tmp2
    ldx oam__cursor
    lda (ptr1),y
    cmp #END_TAG
    beq done
loop:
    clc
    adc tmp1
    sta OAM_BUF+3,x
    iny
    lda (ptr1),y
    clc
    adc tmp2
    sta OAM_BUF+0,x
    iny
    lda (ptr1),y
    sta OAM_BUF+1,x
    iny
    lda (ptr1),y
    sta OAM_BUF+2,x
    iny
    inx
    inx
    inx
    inx
    bne :+
    inc oam__full          ; stop before Y can wrap back to the first entry
    bne done
:
    lda (ptr1),y
    cmp #END_TAG
    bne loop
done:
    stx oam__cursor
exit:
    jmp incsp2
