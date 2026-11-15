.include "m30.inc"
.include "nes/ppu.inc"
.importzp ppu__ctrl_shadow, ptr4, tmp3
.export m30__run, m30__ram

.segment "BSS"
m30__ram:
    .res RAM_ROUTINE_MAX

.segment "CODE"
; ptr4 = the flash routine in ROM, Y = its length. The chip cannot be read
; mid-operation, so the routine runs from RAM, with IRQs masked and the NMI
; off (the vectors live in flash); both come back afterwards, and the bank
; register is rewritten from its shadow because the protocol's unlock writes
; may have hit it. Returns the routine's A.
m30__run:
    php
    sei
    sty tmp3
    ldy #0
copy:
    lda (ptr4),y
    sta m30__ram,y
    iny
    cpy tmp3
    bne copy
    lda ppu__ctrl_shadow
    and #<~PPU_CTRL_NMI
    sta PPU_CTRL
    jsr m30__ram
    sta tmp3
    ldx bank__reg
    txa
    sta bank__conflict,x
    lda ppu__ctrl_shadow
    sta PPU_CTRL
    plp
    lda tmp3
    ldx #0
    rts
