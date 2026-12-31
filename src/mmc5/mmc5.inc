.ifndef NES_LIBRARY
NES_LIBRARY = 1
.endif
.include "nes/bank.inc"
.include "nes/mapper_mmc5.inc"
.include "../mirror.inc"

.import NES_PRG_BANKS, NES_CHR_BANKS
.globalzp bank__prg, bank__data
.global mmc5__chr, mmc5__mirror, bank__misuse

; PRG ROM banks use bit 7. Reject invalid banks and callers in the
; window they would replace, just as the other banked profiles do.
.macro bank_switch shadow, window, reg
    cmp #<(NES_PRG_BANKS * 2)
    bcs done
    tsx
    pha
    lda $0102,x
    and #$E0
    cmp #>window
    bne :+
    jmp bank__misuse
:
    pla
    sta shadow
    ora #$80
    sta reg
done:
    rts
.endmacro
