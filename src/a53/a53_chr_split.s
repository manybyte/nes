.include "a53.inc"
.forceimport bank__restore  ; NMI_MAP writes into the byte NMI_SAVE pushed
.export _a53_chr_split

.segment "BSS"
a53__split:
    .res 1

.segment "NMI_MAP"
    ; merge the split into the CHR shadow and into the byte NMI_SAVE pushed,
    ; so a register write later in the frame keeps the split bank and
    ; NMI_RESTORE leaves it in place
    lda a53__split
    and #3
    sta a53__chr
    tsx
    sta $0101,x
    lda a53__mirror
    and #1
    asl a
    asl a
    asl a
    asl a
    ora a53__chr
    ldx #REG_CHR
    jsr a53__put

.segment "CODE"
_a53_chr_split:
    and #3
    sta a53__split
    rts
