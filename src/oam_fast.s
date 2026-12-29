NES_LIBRARY = 1
.include "nes/oam.inc"
.importzp oam__cursor, oam__full
.forceimport oam__nmi_dma

.segment "ZEROPAGE"
_oam_spr_x:    .res 1
_oam_spr_y:    .res 1
_oam_spr_tile: .res 1

.segment "CODE"
.proc _oam_spr_fast
    ldx oam__full
    bne done
    ldx oam__cursor
    sta OAM_BUF+2,x
    lda _oam_spr_tile
    sta OAM_BUF+1,x
    lda _oam_spr_y
    sta OAM_BUF+0,x
    lda _oam_spr_x
    sta OAM_BUF+3,x
    txa
    clc
    adc #4
    sta oam__cursor
    bne done
    inc oam__full
done:
    rts
.endproc
