.ifdef HARNESS_CHR_RAM
.include "nes/ppu.inc"
.importzp ptr1

.segment "STARTUP_GAME"
    lda #0
    sta PPU_ADDR
    sta PPU_ADDR
    lda #<font
    sta ptr1
    lda #>font
    sta ptr1+1
    ldy #0
upload:
    lda (ptr1),y
    sta PPU_DATA
    inc ptr1
    bne next
    inc ptr1+1
next:
    lda ptr1
    cmp #<font_end
    bne upload
    lda ptr1+1
    cmp #>font_end
    bne upload

.segment "RODATA"
.else
.segment "CHARS"
.endif
font:
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .byte $00, $00, $00, $00, $00, $00, $00, $00
    .res 8, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .byte $70, $88, $98, $A8, $C8, $88, $70, $00
    .res 8, 0
    .byte $20, $60, $20, $20, $20, $20, $70, $00
    .res 8, 0
    .byte $70, $88, $08, $10, $20, $40, $F8, $00
    .res 8, 0
    .byte $F0, $08, $08, $70, $08, $08, $F0, $00
    .res 8, 0
    .byte $10, $30, $50, $90, $F8, $10, $10, $00
    .res 8, 0
    .byte $F8, $80, $F0, $08, $08, $88, $70, $00
    .res 8, 0
    .byte $30, $40, $80, $F0, $88, $88, $70, $00
    .res 8, 0
    .byte $F8, $08, $10, $20, $40, $40, $40, $00
    .res 8, 0
    .byte $70, $88, $88, $70, $88, $88, $70, $00
    .res 8, 0
    .byte $70, $88, $88, $78, $08, $10, $60, $00
    .res 8, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .byte $70, $88, $88, $F8, $88, $88, $88, $00
    .res 8, 0
    .byte $F0, $88, $88, $F0, $88, $88, $F0, $00
    .res 8, 0
    .byte $70, $88, $80, $80, $80, $88, $70, $00
    .res 8, 0
    .byte $E0, $90, $88, $88, $88, $90, $E0, $00
    .res 8, 0
    .byte $F8, $80, $80, $F0, $80, $80, $F8, $00
    .res 8, 0
    .byte $F8, $80, $80, $F0, $80, $80, $80, $00
    .res 8, 0
    .res 16, 0
    .res 16, 0
    .byte $70, $20, $20, $20, $20, $20, $70, $00
    .res 8, 0
    .res 16, 0
    .res 16, 0
    .byte $80, $80, $80, $80, $80, $80, $F8, $00
    .res 8, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .byte $F0, $88, $88, $F0, $80, $80, $80, $00
    .res 8, 0
    .res 16, 0
    .res 16, 0
    .byte $78, $80, $80, $70, $08, $08, $F0, $00
    .res 8, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
    .res 16, 0
font_end:
