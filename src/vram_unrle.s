NES_LIBRARY = 1
.include "nes/vram.inc"
.include "nes/ppu.inc"
.importzp ptr1, tmp1, tmp2

.segment "CODE"
_vram_unrle:
    sta ptr1
    stx ptr1+1
    ldy #0
    sty tmp2
    lda (ptr1),y
    sta tmp1
    iny
next:
    lda (ptr1),y
    iny
    bne literal_check
    inc ptr1+1
literal_check:
    cmp tmp1
    beq run
    sta PPU_DATA
    sta tmp2
    bne next
run:
    lda (ptr1),y
    iny
    bne run_check
    inc ptr1+1
run_check:
    tax
    beq done
    lda tmp2
repeat:
    sta PPU_DATA
    dex
    bne repeat
    beq next
done:
    rts
