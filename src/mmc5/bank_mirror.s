.include "mmc5.inc"

.segment "RODATA"
nametable_modes:
    .byte $44, $50, $00, $55    ; vertical, horizontal, one-screen low/high

.segment "CODE"
_bank_mirror:
    cmp #BANK_MIRROR_FOUR
    bcs done
    sta mmc5__mirror
retry:
    ldx mmc5__mirror
    lda nametable_modes,x
    sta MMC5_NAMETABLES
    cpx mmc5__mirror
    bne retry
done:
    rts
