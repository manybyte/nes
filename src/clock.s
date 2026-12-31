NES_LIBRARY = 1
.include "nes/clock.inc"
.importzp nmi__frames, ptr1
.import popptr1

.segment "CODE"
.proc _clock_start
    tax
    bne :+
    inx                         ; a zero period cannot make progress
:
    jsr popptr1                 ; preserves X, clears Y
    txa
    sta (ptr1),y
    jmp clock__restart
.endproc

.proc _clock_reset
    sta ptr1
    stx ptr1+1
    ldy #game_clock::period
    lda (ptr1),y
    jmp clock__restart
.endproc

.proc clock__restart
    ldy #game_clock::remaining
    sta (ptr1),y
    iny
    lda nmi__frames
    sta (ptr1),y
    rts
.endproc

.proc _clock_poll
    sta ptr1
    stx ptr1+1
    ldy #game_clock::remaining
    lda (ptr1),y
    beq idle
    iny
    ldx nmi__frames             ; one sample, even if an NMI interrupts
    txa
    sec
    sbc (ptr1),y                ; delta modulo 256
    beq idle
    pha
    txa
    sta (ptr1),y
    pla
    dey
    ldx #0
    sec
    sbc (ptr1),y                ; first tick may be partial
    bcc save
    dey
tick:
    inx
    sbc (ptr1),y                ; carry set until less than one period left
    bcs tick
    iny
save:
    eor #$ff                    ; negate underflow with carry clear
    adc #1
    sta (ptr1),y
    txa
    ldx #0
    rts
idle:
    lda #0
    tax
    rts
.endproc

.proc _clock_pause
    jsr _clock_poll             ; account for time up to the pause
    tax
    ldy #game_clock::remaining
    lda (ptr1),y
    beq done
    iny
    sta (ptr1),y                ; reuse last for the suspended count
    dey
    lda #0
    sta (ptr1),y
done:
    txa
    ldx #0
    rts
.endproc

.proc _clock_resume
    sta ptr1
    stx ptr1+1
    ldy #game_clock::remaining
    lda (ptr1),y
    bne done
    iny
    lda (ptr1),y
    jmp clock__restart
done:
    rts
.endproc
