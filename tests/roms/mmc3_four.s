.include "nes/bank.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.export _main
.export NES_MIRRORING: absolute = 3

PPU_CTRL   = $2000
PPU_STATUS = $2002
PPU_ADDR   = $2006
PPU_DATA   = $2007

.segment "BSS"
seen: .res 4

.macro fail pcode
    lda #pcode
    jmp _test_fail
.endmacro

.macro four_screens pcode
    jsr probe_nametables
    ldx #3
:
    txa
    clc
    adc #1
    cmp seen,x
    beq :+
    fail pcode
:
    dex
    bpl :--
    jsr _bank_mirror_get
    cmp #BANK_MIRROR_FOUR
    beq :+
    fail pcode + 1
:
.endmacro

.segment "CODE"
_main:
    lda #0
    sta PPU_CTRL
    four_screens 1
    lda #BANK_MIRROR_H
    jsr _bank_mirror
    four_screens 3
    lda #BANK_MIRROR_V
    jsr _bank_mirror
    four_screens 5
    jmp _test_pass

probe_nametables:
    ldx #0
write:
    bit PPU_STATUS
    lda addresses,x
    sta PPU_ADDR
    lda #0
    sta PPU_ADDR
    inx
    stx PPU_DATA
    cpx #4
    bne write
    ldx #0
read:
    bit PPU_STATUS
    lda addresses,x
    sta PPU_ADDR
    lda #0
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    sta seen,x
    inx
    cpx #4
    bne read
    rts

.segment "RODATA"
addresses:
    .byte $20, $24, $28, $2C
