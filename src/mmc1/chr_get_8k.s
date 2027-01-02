NES_LIBRARY = 1
.include "nes/chr.inc"
.importzp mmc1__ctrl, mmc1__chr0, mmc1__chr1
.export _chr_get_8k
.segment "CODE"
_chr_get_8k:
    lda mmc1__ctrl
    and #$10
    beq whole
    lda mmc1__chr0
    lsr a
    bcs unknown
    asl a
    ora #1
    cmp mmc1__chr1
    bne unknown
whole:
    lda mmc1__chr0
    lsr a
    cmp #<(CHR_CAPACITY_KIB / 8)
    bcs unknown
    ldx #0
    rts
unknown:
    lda #CHR_BANK_UNKNOWN
    ldx #0
    rts
