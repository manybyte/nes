NES_LIBRARY = 1
.include "nes/oam.inc"
.include "nes/oam_meta_core.inc"
.importzp c_sp, ptr1, tmp1, tmp2, oam__cursor, oam__full
.import incsp2
.forceimport oam__nmi_dma

ARG_X   = 1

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
    nes_oam_meta_records OAM_BUF, oam__cursor, oam__full, ptr1, tmp1, tmp2, 0
exit:
    jmp incsp2
