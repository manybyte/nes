.include "a53.inc"
.import bank__misuse
.forceimport bank__restore
.export _bank_prg

.segment "CODE"
_bank_prg:
    tsx
    pha
    lda $0102,x
    asl a
    bcc ok
    bmi ok
    jmp bank__misuse
ok:
    pla
    and #$0F
    sta bank__prg
retry:
    lda a53__mirror
    and #1
    sta a53__page              ; the page sent with this write
    asl a
    asl a
    asl a
    asl a
    ora bank__prg
    ldx #REG_PRG
    jsr a53__put
    lda a53__mirror            ; an NMI moved the page between shadow and write: redo
    and #1
    cmp a53__page
    bne retry
    rts
