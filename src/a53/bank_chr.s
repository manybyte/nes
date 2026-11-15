.include "a53.inc"
.forceimport bank__restore
.export _bank_chr

.segment "CODE"
_bank_chr:
    and #3
    sta a53__chr
retry:
    lda a53__mirror
    and #1
    sta a53__page              ; the page sent with this write
    asl a
    asl a
    asl a
    asl a
    ora a53__chr
    ldx #REG_CHR
    jsr a53__put
    eor a53__chr               ; the whole value: bits 0-1 are the bank, bit 4 the page
    and #3                     ; an NMI moved the bank between the shadow store
    bne retry                  ; and the write: redo the value from the shadows
    lda a53__mirror            ; the page: the tracker holds the page sent
    and #1
    cmp a53__page
    bne retry
    rts
