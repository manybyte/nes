.include "mmc5.inc"

.segment "CODE"
_bank_chr:
    cmp #<NES_CHR_BANKS
    bcs done
    sta mmc5__chr
retry:
    ldx mmc5__chr
    lda #0
    sta MMC5_CHR_MODE
    sta MMC5_CHR_UPPER
    stx MMC5_CHR_BACKGROUND + 3
    stx MMC5_CHR_SPRITE + 7
    cpx mmc5__chr
    bne retry
done:
    rts
