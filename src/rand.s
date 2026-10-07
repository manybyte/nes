NES_LIBRARY = 1
.include "nes/rand.inc"
.importzp tmp1
.export rand__state, rand__byte

.segment "DATA"
rand__state:
    .word $ACE1

.segment "CODE"
rand__byte:
    lda rand__state
    sta tmp1
    asl a
    eor tmp1
    asl a
    asl a
    eor tmp1
    asl a
    asl a
    asl a
    eor rand__state+1
    tay
    lda tmp1
    lsr a
    lsr a
    eor tmp1
    lsr a
    eor tmp1
    lsr a
    lsr a
    eor tmp1
    sta rand__state+1
    tax
    tya
    sta rand__state
    rts

.proc _rand_seed
    sta rand__state
    stx rand__state+1
    ora rand__state+1
    bne done
    inc rand__state
done:
    rts
.endproc

.proc _rand_u8
    jsr rand__byte
    ldx #0
    rts
.endproc

.proc _rand_u16
    jsr rand__byte
    jmp rand__byte
.endproc
