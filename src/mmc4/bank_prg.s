.include "mmc4.inc"
.forceimport bank__restore

.segment "CODE"
_bank_prg:
    cmp #<NES_PRG_BANKS
    bcs done
    tsx
    pha
    lda $0102,x
    and #$C0
    cmp #$80
    bne :+
    jmp bank__misuse
:
    pla
    sta bank__prg
    sta MMC4_PRG_BANK
done:
    rts
