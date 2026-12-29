.import cnrom__chr
.export _bank_chr

.segment "RODATA"
; Drive exactly the byte already present in ROM to avoid bus conflicts.
latch:
    .byte 0, 1, 2, 3

.segment "CODE"
_bank_chr:
    cmp #4
    bcs done
    sta cnrom__chr
retry:
    tax
    sta latch,x
    lda cnrom__chr           ; a hook may have changed CHR before the write
    cpx cnrom__chr
    bne retry
done:
    rts
