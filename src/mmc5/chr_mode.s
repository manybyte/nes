.include "mmc5.inc"
.include "../chr_native.inc"
.export _mmc5_chr_mode, mmc5__mode
.segment "BSS"
mmc5__mode: .res 1
.segment "CODE"
_mmc5_chr_mode:
    cmp #4
    bcs invalid
    sta mmc5__mode
    sta MMC5_CHR_MODE
    lda #CHR_BANK_UNKNOWN
    sta mmc5__chr
    chr_ok
invalid:
    chr_bad
