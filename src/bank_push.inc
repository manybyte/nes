NES_LIBRARY = 1
.include "nes/bank.inc"
.import NES_PRG_BANKS, bank__stack, bank__depth

; Tail-call the mapper so its caller-window guard sees the original PC.
.macro push_bank shadow, count
.importzp shadow
.segment "CODE"
valid:
    cmp #<(count)
    bcs done
    ldx bank__depth
    cpx #BANK_STACK_DEPTH
done:
    rts

_bank_can_push:
    jsr valid
    lda #0
    ldx #0
    bcs :+
    lda #1
:
    rts

_bank_push:
    jsr valid
    bcs done
    pha
    lda shadow
    sta bank__stack,x
    inx
    stx bank__depth
    pla
    jmp _bank_data
.endmacro
