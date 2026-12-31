.include "mmc4.inc"

.segment "CODE"
_bank_mirror:
    cmp #BANK_MIRROR_LOW
    bcs done
    sta mmc4__mirror
retry:
    ldx mmc4__mirror
    stx MMC4_MIRROR
    cpx mmc4__mirror
    bne retry
done:
    rts
