.ifndef NES_PPU_INC
NES_PPU_INC = 1

.include "nes/sys.inc"

PPU_CTRL   = $2000
PPU_MASK   = $2001
PPU_STATUS = $2002
PPU_SCROLL = $2005
PPU_ADDR   = $2006
PPU_DATA   = $2007

PPU_CTRL_INC32    = $04
PPU_CTRL_SPR_1000 = $08
PPU_CTRL_BG_1000  = $10
PPU_CTRL_SPR_8X16 = $20
PPU_CTRL_NMI      = $80

PPU_MASK_GRAY     = $01
PPU_MASK_BG_LEFT  = $02
PPU_MASK_SPR_LEFT = $04
PPU_MASK_BG       = $08
PPU_MASK_SPR      = $10
PPU_MASK_EMPH_R   = $20
PPU_MASK_EMPH_G   = $40
PPU_MASK_EMPH_B   = $80

.define PPU_NT_ADDR(nt, column, row) ($2000 + (nt) * $400 + (row) * 32 + (column))
.define PPU_AT_ADDR(nt)       ($23C0 + (nt) * $400)

.global _ppu_on
.global _ppu_off
.global _ppu_set_mask
.global _ppu_get_mask
.global _ppu_set_ctrl
.global _ppu_get_ctrl
.global _ppu_scroll

.if .not .definedmacro(nes__ldax)
.macro nes__ldax arg
    .if (.match (.left (1, {arg}), #))
        lda #<(.right (.tcount ({arg})-1, {arg}))
        ldx #>(.right (.tcount ({arg})-1, {arg}))
    .else
        lda arg
        ldx 1+(arg)
    .endif
.endmacro
.endif

.macro ppu_scroll px, py
    .import pushax
    nes__ldax px
    jsr pushax
    nes__ldax py
    jsr _ppu_scroll
.endmacro

.endif
