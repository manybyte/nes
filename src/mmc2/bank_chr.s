.include "mmc2.inc"

.segment "CODE"
_bank_chr:
    cmp #<NES_CHR_BANKS
    bcs done
    sta mmc2__chr
retry:
    ldx mmc2__chr
    txa
    asl
    sta MMC2_CHR_LOW_FD
    sta MMC2_CHR_LOW_FE
    ora #1
    sta MMC2_CHR_HIGH_FD
    sta MMC2_CHR_HIGH_FE
    cpx mmc2__chr
    bne retry
done:
    rts
