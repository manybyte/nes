.include "mmc3.inc"
.forceimport bank__restore

HALF_PAGES = 4

.segment "CODE"
_bank_chr:
    asl a
    asl a
    asl a
    bit mmc3__invert
    bpl layout
    eor #HALF_PAGES
layout:
    ldx #MMC3_CHR_1K_1C00
next:
    pha
    eor mmc3__layout,x
    sta mmc3__chr,x
    jsr mmc3__put
    pla
    dex
    bpl next
    rts
