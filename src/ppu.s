NES_LIBRARY = 1
.include "nes/ppu.inc"
.include "nes/nmi.inc"
.importzp c_sp, tmp1
.import incsp2
.exportzp ppu__ctrl_shadow, ppu__mask_shadow, ppu__scroll_x, ppu__scroll_y

.segment "ZEROPAGE"
ppu__ctrl_shadow: .res 1
ppu__mask_shadow: .res 1
ppu__scroll_x:    .res 1
ppu__scroll_y:    .res 1

.segment "CODE"
.proc _ppu_set_ctrl
    ora #PPU_CTRL_NMI
    sta ppu__ctrl_shadow
    rts
.endproc

.proc _ppu_get_ctrl
    lda ppu__ctrl_shadow
    ldx #0
    rts
.endproc

.proc _ppu_set_mask
    sta ppu__mask_shadow
    rts
.endproc

.proc _ppu_on
    lda #PPU_MASK_BG | PPU_MASK_SPR | PPU_MASK_BG_LEFT | PPU_MASK_SPR_LEFT
    sta ppu__mask_shadow
    jmp _nmi_wait
.endproc

.proc _ppu_off
    lda #0
    sta ppu__mask_shadow
    jmp _nmi_wait
.endproc

.proc _ppu_get_mask
    lda ppu__mask_shadow
    ldx #0
    rts
.endproc

.proc _ppu_scroll
    SCREEN_HEIGHT = 240
    NT_BITS       = $03
    NT_LOWER      = $02

    ldy #0
    sty tmp1
    cpx #0
    bne lower
    cmp #SCREEN_HEIGHT
    bcc upper
lower:
    sec
    sbc #SCREEN_HEIGHT
    ldy #NT_LOWER
    sty tmp1
upper:
    sta ppu__scroll_y
    ldy #0
    lda (c_sp),y
    sta ppu__scroll_x
    iny
    lda (c_sp),y
    and #1
    ora tmp1
    sta tmp1
    lda ppu__ctrl_shadow
    and #<~NT_BITS
    ora tmp1
    sta ppu__ctrl_shadow
    jmp incsp2
.endproc
