NES_LIBRARY = 1
.include "nes/vram.inc"
.include "nes/ppu.inc"
.importzp ppu__ctrl_shadow, c_sp, tmp1, ptr1
.import incsp1, incsp2

.segment "CODE"
.proc _vram_addr
    bit PPU_STATUS
    stx PPU_ADDR
    sta PPU_ADDR
    rts
.endproc

.proc _vram_inc
    tax
    lda ppu__ctrl_shadow
    and #<~PPU_CTRL_INC32
    cpx #0
    beq store
    ora #PPU_CTRL_INC32
store:
    sta ppu__ctrl_shadow
    sta PPU_CTRL
    rts
.endproc

.proc _vram_put
    sta PPU_DATA
    rts
.endproc

.proc _vram_fill
    sta tmp1
    ldy #0
    lda (c_sp),y
    cpx #0
    beq remainder
page:
    sta PPU_DATA
    dey
    bne page
    dex
    bne page
remainder:
    ldy tmp1
    beq done
tail:
    sta PPU_DATA
    dey
    bne tail
done:
    jmp incsp1
.endproc

_vram_read:
    cpx #0
    bne prime
    cmp #0
    bne prime
    jmp incsp2
prime:
    bit PPU_DATA                ; prime the buffer without changing A
.proc _vram_read_raw
    sta tmp1
    ldy #1
    lda (c_sp),y
    sta ptr1+1
    dey
    lda (c_sp),y
    sta ptr1
    cpx #0
    beq remainder
page:
    lda PPU_DATA
    sta (ptr1),y
    iny
    bne page
    inc ptr1+1
    dex
    bne page
remainder:
    ldx tmp1
    beq done
tail:
    lda PPU_DATA
    sta (ptr1),y
    iny
    dex
    bne tail
done:
    jmp incsp2
.endproc

.proc _vram_write
    sta tmp1
    ldy #1
    lda (c_sp),y
    sta ptr1+1
    dey
    lda (c_sp),y
    sta ptr1
    cpx #0
    beq remainder
page:
    lda (ptr1),y
    sta PPU_DATA
    iny
    bne page
    inc ptr1+1
    dex
    bne page
remainder:
    ldx tmp1
    beq done
tail:
    lda (ptr1),y
    sta PPU_DATA
    iny
    dex
    bne tail
done:
    jmp incsp2
.endproc
