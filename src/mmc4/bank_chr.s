.include "mmc4.inc"

.segment "CODE"
_bank_chr:
    cmp #<NES_CHR_BANKS
    bcs done
    sta mmc4__chr
retry:
    ldx mmc4__chr
    txa
    asl
    sta MMC4_CHR_LOW_FD
    sta MMC4_CHR_LOW_FE
    ora #1
    sta MMC4_CHR_HIGH_FD
    sta MMC4_CHR_HIGH_FE
    cpx mmc4__chr
    bne retry
done:
    rts
