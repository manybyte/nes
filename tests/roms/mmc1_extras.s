.include "nes/bank.inc"
.include "nes/mapper_mmc1.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.export _main

PPU_CTRL   = $2000
PPU_STATUS = $2002
PPU_ADDR   = $2006
PPU_DATA   = $2007
WRAM       = $6000
DEFAULT    = $1E

.segment "BSS"
seen: .res 4

.macro fail pcode
    lda #pcode
    jmp _test_fail
.endmacro

.macro expect_a pvalue, pcode
    cmp #pvalue
    beq :+
    fail pcode
:
.endmacro

.macro nametables p0, p1, p2, p3, pcode
    jsr probe_nametables
    lda seen
    expect_a p0, pcode
    lda seen+1
    expect_a p1, pcode
    lda seen+2
    expect_a p2, pcode
    lda seen+3
    expect_a p3, pcode
.endmacro

.segment "CODE"
_main:
    lda #0
    sta PPU_CTRL
    jsr _mmc1_control_get
    expect_a DEFAULT, 1
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_V, 2
    nametables 3, 4, 3, 4, 3

    lda #BANK_MIRROR_H
    jsr _bank_mirror
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_H, 4
    nametables 2, 2, 4, 4, 5
    lda #BANK_MIRROR_LOW
    jsr _bank_mirror
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_LOW, 6
    nametables 4, 4, 4, 4, 7
    lda #BANK_MIRROR_HIGH
    jsr _bank_mirror
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_HIGH, 8

    lda #(MMC1_PRG_FIX_LAST | MMC1_CHR_4K | MMC1_MIRROR_H)
    jsr _mmc1_control
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_H, 9
    jsr _mmc1_reset
    jsr _mmc1_control_get
    expect_a DEFAULT, 10
    nametables 3, 4, 3, 4, 11

    lda #$55
    sta WRAM
    lda WRAM
    cmp #$55
    bne protected
    fail 12
protected:
    lda #1
    jsr _mmc1_wram
    lda #$5A
    sta WRAM
    lda WRAM
    expect_a $5A, 13
    lda #0
    jsr _mmc1_wram
    lda #$11
    sta WRAM
    lda WRAM
    expect_a $5A, 14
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
