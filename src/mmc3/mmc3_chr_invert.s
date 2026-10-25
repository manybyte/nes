.include "mmc3.inc"
.forceimport bank__restore

.segment "CODE"
_mmc3_chr_invert:
    cmp #1
    lda #0
    ror a
    sta mmc3__invert
    eor bank__reg
    and #INVERT
    eor bank__reg
    sta bank__reg
    sta REG_SELECT
    rts
