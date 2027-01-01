NES_LIBRARY = 1
.include "nes/oam.inc"
.importzp c_sp, oam__full
.import oam_meta_clip_asm_ready
.import incsp4

.segment "CODE"
.proc _oam_meta_spr_clipped
    ldy oam__full
    bne exit
    sta oam_clip_data
    stx oam_clip_data+1
    ldy #0
    lda (c_sp),y
    sta oam_clip_y
    iny
    lda (c_sp),y
    sta oam_clip_y+1
    iny
    lda (c_sp),y
    sta oam_clip_x
    iny
    lda (c_sp),y
    sta oam_clip_x+1
    jsr oam_meta_clip_asm_ready
exit:
    jmp incsp4
.endproc
