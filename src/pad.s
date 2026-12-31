NES_LIBRARY = 1
.include "nes/pad.inc"
.importzp tmp1, tmp2
.export pad__read, pad__commit
.export pad__held, pad__pressed, pad__released

.segment "BSS"
pad__held:     .res 2
pad__pressed:  .res 2
pad__released: .res 2

.segment "CODE"
.proc _pad_poll
    tax
    jsr pad__read
again:
    sta tmp1
    jsr pad__read
    cmp tmp1
    bne again
.endproc

.proc pad__commit
    lda pad__held,x
    eor #$FF
    and tmp1
    sta pad__pressed,x
    lda tmp1
    eor #$FF
    and pad__held,x
    sta pad__released,x
    lda tmp1
    sta pad__held,x
    ldx #0
    rts
.endproc

.proc pad__read
    ldy #1
    sty PAD_PORT1
    dey
    sty PAD_PORT1
    lda #$01
    sta tmp2
bit_loop:
    lda PAD_PORT1,x
    and #$03
    cmp #$01
    rol tmp2
    bcc bit_loop
    lda tmp2
    rts
.endproc

.proc _pad_held
    tax
    lda pad__held,x
    ldx #0
    rts
.endproc

.proc _pad_pressed
    tax
    lda pad__pressed,x
    ldx #0
    rts
.endproc

.proc _pad_released
    tax
    lda pad__released,x
    ldx #0
    rts
.endproc
