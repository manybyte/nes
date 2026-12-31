.include "mmc4.inc"

.segment "CODE"
_bank_far:
    pha
    pha
    txa
    pha
    tsx
    lda bank__prg
    sta $0103,x
    pla
    tax
    pla
    jsr bank__farjmp
    pha
    txa
    pha
    tsx
    lda $0103,x
    jsr _bank_prg
    tsx
    lda $0102,x
    sta $0103,x
    pla
    tax
    pla
    pla
    rts

bank__farjmp:
    pha
    txa
    pha
    lda tmp4
    jsr _bank_prg
    pla
    tax
    pla
    jmp (ptr4)
