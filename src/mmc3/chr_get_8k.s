.include "mmc3.inc"
.include "nes/chr.inc"
.export _chr_get_8k
.segment "CODE"
_chr_get_8k:
    lda mmc3__chr
    and #$F8
    bit mmc3__invert
    bpl normal
    ora #4
normal:
    ldx #5
next:
    pha
    eor mmc3__layout,x
    eor mmc3__chr,x
    beq match
    cpx #2                  ; R0/R1 ignore bit zero in their 2 KiB registers
    bcs unknown_pop
    cmp #1
    bne unknown_pop
match:
    pla
    dex
    bpl next
    lsr a
    lsr a
    lsr a
    cmp #<(CHR_CAPACITY_KIB / 8)
    bcs unknown
    ldx #0
    rts
unknown_pop:
    pla
unknown:
    lda #CHR_BANK_UNKNOWN
    ldx #0
    rts
