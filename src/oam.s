NES_LIBRARY = 1
.include "nes/oam.inc"
.include "nes/ppu.inc"
.importzp c_sp, ptr1, tmp1, ppu__ctrl_shadow
.import incsp3
.exportzp oam__cursor, oam__full
.export oam__nmi_dma

.segment "ZEROPAGE"
oam__cursor: .res 1
oam__full:   .res 1

OAM_ADDR    = $2003
OAM_DMA     = $4014
OAM_SPRITES = 64
OAM_ENTRY   = 4
HIDDEN_Y    = $FF

.segment "NMI_OAM"
oam__nmi_dma:
    lda #0
    sta OAM_ADDR
    lda #>OAM_BUF
    sta OAM_DMA

.segment "CODE"
.proc _oam_clear
    lda #HIDDEN_Y
    ldx #0
    stx oam__cursor
    stx oam__full
.endproc

oam__hide_from:
.repeat OAM_SPRITES, i
    sta OAM_BUF+i*OAM_ENTRY
.endrepeat
    rts

.proc _oam_spr
    ARG_TILE = 0
    ARG_Y    = 1
    ARG_X    = 2

    ldx oam__full
    bne done
    ldx oam__cursor
    sta OAM_BUF+2,x
    ldy #ARG_TILE
    lda (c_sp),y
    sta OAM_BUF+1,x
    ldy #ARG_Y
    lda (c_sp),y
    sta OAM_BUF+0,x
    ldy #ARG_X
    lda (c_sp),y
    sta OAM_BUF+3,x
    txa
    clc
    adc #4
    sta oam__cursor
    bne done
    inc oam__full
done:
    jmp incsp3
.endproc

.proc _oam_set
    ENTRY_MASK = $FC

    ldx #0
    stx oam__full
    and #ENTRY_MASK
    sta oam__cursor
    rts
.endproc

.proc _oam_get
    lda oam__cursor
    ldx #0
    rts
.endproc

.proc _oam_size
    cmp #1
    lda ppu__ctrl_shadow
    and #<~PPU_CTRL_SPR_8X16
    bcc store
    ora #PPU_CTRL_SPR_8X16
store:
    sta ppu__ctrl_shadow
    rts
.endproc

.proc _oam_full
    lda oam__full
    ldx #0
    rts
.endproc

.proc _oam_hide_rest
    lda oam__full
    beq :+
    rts
:
    lda oam__cursor
    lsr a
    lsr a
    sta tmp1
    asl a
    adc tmp1
    adc #<oam__hide_from
    sta ptr1
    lda #>oam__hide_from
    adc #0
    sta ptr1+1
    lda #HIDDEN_Y
    jmp (ptr1)
.endproc
