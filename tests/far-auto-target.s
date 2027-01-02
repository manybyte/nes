; External symbols exercise linker metadata across translation units.
.include "nes/bank.inc"
.export SimpleTarget, FixedTarget
.segment "CODE"
FixedTarget:
    jmp _bank_prg_get
.ifdef FLAT
.segment "PRG0"
.else
.segment "PRG2"
.endif
SimpleTarget:
    lda #$51
    ldx #$62
    ldy #$73
    rts
