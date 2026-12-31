.include "mmc2.inc"

.segment "CODE"
_bank_mirror:
    cmp #BANK_MIRROR_LOW
    bcs done
    sta mmc2__mirror
retry:
    ldx mmc2__mirror
    stx MMC2_MIRROR
    cpx mmc2__mirror
    bne retry
done:
    rts
