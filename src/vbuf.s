NES_LIBRARY = 1
.include "nes/vbuf.inc"
.include "nes/ppu.inc"
.importzp ptr2, tmp1, tmp2, tmp3, c_sp, ptr1, nmi__tmp, nmi__sp, ppu__ctrl_shadow
.import incsp4, incsp3, incsp2
.exportzp vbuf__len
.export vbuf__buf, vbuf__open, vbuf__run, vbuf__nmi_flush, vbuf__tail

VBUF_STEP   = 4
VBUF_ACROSS = $80
VBUF_DOWN   = $84

.segment "ZEROPAGE"
vbuf__len: .res 1

.segment "VBUF"
vbuf__buf: .res VBUF_SIZE

.assert vbuf__buf = $0100, lderror, "vbuf__buf must sit at the stack page base"

.segment "CODE"
.proc vbuf__open
    cmp #0
    beq full
    sta tmp1
    stx tmp2
    clc
    adc #VBUF_HEAD
    bcs full
    adc vbuf__len
    bcs full
    cmp #VBUF_SIZE+1
    bcs full
    ldx vbuf__len
    sta vbuf__len
    lda tmp2
    sta vbuf__buf,x
    lda ptr2+1
    and #$3F
    sta vbuf__buf+1,x
    lda ptr2
    sta vbuf__buf+2,x
    lda #0
    sta tmp2
    lda tmp1
    asl a
    rol tmp2
    asl a
    rol tmp2
    sta tmp3
    lda #<(vbuf__tail-1)
    sec
    sbc tmp3
    sta vbuf__buf+3,x
    lda #>(vbuf__tail-1)
    sbc tmp2
    sta vbuf__buf+4,x
    txa
    clc
    adc #VBUF_HEAD
    tax
    clc
    rts
full:
    sec
    rts
.endproc

.proc vbuf__run
    stx tmp2
    ldy #2
    pha
    lda (c_sp),y
    sta ptr2
    iny
    lda (c_sp),y
    sta ptr2+1
    ldy #0
    lda (c_sp),y
    sta ptr1
    iny
    lda (c_sp),y
    sta ptr1+1
    pla
    ldx tmp2
    jsr vbuf__open
    bcs drop
    ldy #0
copy:
    lda (ptr1),y
    sta vbuf__buf,x
    inx
    iny
    cpy tmp1
    bne copy
drop:
    jmp incsp4
.endproc

.segment "NMI_VBUF"
vbuf__nmi_flush:
    ldx vbuf__len
    bne start
    jmp skip
start:
    lda vbuf__buf,x
    sta nmi__tmp
    lda vbuf__buf+3,x
    sta nmi__tmp+1
    lda vbuf__buf+4,x
    sta nmi__tmp+2
    lda ppu__ctrl_shadow
    sta vbuf__buf,x
    lda #<(done-1)
    sta vbuf__buf+3,x
    lda #>(done-1)
    sta vbuf__buf+4,x
    tsx
    stx nmi__sp
    ldx #$FF
    txs
    jmp vbuf__tail
block:
.repeat VBUF_SIZE-VBUF_HEAD
    pla
    sta PPU_DATA
.endrepeat
vbuf__tail:
    .assert vbuf__tail - block = VBUF_STEP * (VBUF_SIZE-VBUF_HEAD), error, "run block pairs must be VBUF_STEP bytes each"
    pla
    sta PPU_CTRL
    pla
    sta PPU_ADDR
    pla
    sta PPU_ADDR
    rts
done:
    ldx nmi__sp
    txs
    ldx vbuf__len
    lda nmi__tmp
    sta vbuf__buf,x
    lda nmi__tmp+1
    sta vbuf__buf+3,x
    lda nmi__tmp+2
    sta vbuf__buf+4,x
    lda #0
    sta vbuf__len
skip:

.segment "CODE"
.proc _vbuf_put
    pha
    ldy #0
    lda (c_sp),y
    sta ptr2
    iny
    lda (c_sp),y
    sta ptr2+1
    lda #1
    ldx #VBUF_ACROSS
    jsr vbuf__open
    pla
    bcs drop
    sta vbuf__buf,x
drop:
    jmp incsp2
.endproc

.proc _vbuf_write
    ldx #VBUF_ACROSS
    jmp vbuf__run
.endproc

.proc _vbuf_write_v
    ldx #VBUF_DOWN
    jmp vbuf__run
.endproc

.proc _vbuf_fill_v
    ldx #VBUF_DOWN
    bne vbuf__fill
.endproc

.proc _vbuf_fill
    ldx #VBUF_ACROSS
.endproc

.proc vbuf__fill
    ldy #1
    pha
    lda (c_sp),y
    sta ptr2
    iny
    lda (c_sp),y
    sta ptr2+1
    pla
    jsr vbuf__open
    bcs drop
    ldy #0
    lda (c_sp),y
    ldy tmp1
fill:
    sta vbuf__buf,x
    inx
    dey
    bne fill
drop:
    jmp incsp3
.endproc

.proc _vbuf_free
    lda #VBUF_SIZE
    sec
    sbc vbuf__len
    ldx #0
    rts
.endproc
