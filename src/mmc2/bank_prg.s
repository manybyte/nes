.include "mmc2.inc"
.forceimport bank__restore

.segment "CODE"
_bank_prg:
    cmp #<(NES_PRG_BANKS * 2)
    bcs done
    tsx
    pha
    lda $0102,x
    and #$E0
    cmp #$80
    bne :+
    jmp bank__misuse
:
    pla
    sta bank__prg
    sta MMC2_PRG_BANK
done:
    rts
