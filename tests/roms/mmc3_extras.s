.include "nes/bank.inc"
.include "nes/mapper_mmc3.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.export _main

PPU_CTRL   = $2000
PPU_STATUS = $2002
PPU_ADDR   = $2006
PPU_DATA   = $2007
WRAM       = $6000
MARK       = $E0

.segment "PRG0"
    .byte MARK
.segment "PRG1"
    .byte MARK + 1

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
    lda $8000
    expect_a MARK, 1
    lda $A000
    expect_a MARK + 1, 2
    jsr _bank_prg_get
    expect_a 0, 3
    jsr _bank_data_get
    expect_a 1, 4
    jsr _bank_chr_get
    expect_a 0, 5
    ldx #MMC3_CHR_1K_1C00
layout:
    txa
    pha
    jsr _mmc3_chr_get
    sta seen
    pla
    tax
    lda seen
    cmp default_chr,x
    beq :+
    fail 6
:
    dex
    bpl layout

    lda WRAM
    eor #$FF
    sta seen
    sta WRAM
    lda WRAM
    cmp seen
    bne protected
    fail 7
protected:

    jsr _bank_mirror_get
    expect_a BANK_MIRROR_V, 8
    nametables 3, 4, 3, 4, 9
    lda #BANK_MIRROR_H
    jsr _bank_mirror
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_H, 10
    nametables 2, 2, 4, 4, 11
    lda #BANK_MIRROR_LOW
    jsr _bank_mirror
    lda #BANK_MIRROR_HIGH
    jsr _bank_mirror
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_H, 12
    nametables 2, 2, 4, 4, 13
    lda #BANK_MIRROR_V
    jsr _bank_mirror
    nametables 3, 4, 3, 4, 14

    lda #MMC3_WRAM_ON
    jsr _mmc3_wram
    lda #$5A
    sta WRAM
    lda WRAM
    expect_a $5A, 15
    lda #MMC3_WRAM_READONLY
    jsr _mmc3_wram
    lda #$11
    sta WRAM
    lda WRAM
    expect_a $5A, 16
    lda #MMC3_WRAM_OFF
    jsr _mmc3_wram
    lda #$22
    sta WRAM
    lda #MMC3_WRAM_READONLY
    jsr _mmc3_wram
    lda WRAM
    expect_a $5A, 17
    lda #MMC3_WRAM_OFF
    jsr _mmc3_wram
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
default_chr:
    .byte 0, 2, 4, 5, 6, 7
