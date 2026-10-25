.include "nes/bank.inc"
.include "nes/mapper_mmc3.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail, pusha
.export _main
.export NES_CHR_BANKS: absolute = 4

PPU_CTRL   = $2000
PPU_STATUS = $2002
PPU_ADDR   = $2006
PPU_DATA   = $2007
PAGES      = 32

.segment "CHARS"
.repeat PAGES, page
    .byte page
    .res $03FF
.endrepeat

.macro fail pcode
    lda #pcode
    jmp _test_fail
.endmacro

.macro pages p0, p1, p2, p3, p4, p5, p6, p7, pcode
    ldx #pcode
    lda #p0
    ldy #$00
    jsr expect_page
    lda #p1
    ldy #$04
    jsr expect_page
    lda #p2
    ldy #$08
    jsr expect_page
    lda #p3
    ldy #$0C
    jsr expect_page
    lda #p4
    ldy #$10
    jsr expect_page
    lda #p5
    ldy #$14
    jsr expect_page
    lda #p6
    ldy #$18
    jsr expect_page
    lda #p7
    ldy #$1C
    jsr expect_page
.endmacro

.macro chr preg, pbank
    lda #preg
    jsr pusha
    lda #pbank
    jsr _mmc3_chr
.endmacro

.macro chr_get preg, pbank, pcode
    lda #preg
    jsr _mmc3_chr_get
    cmp #pbank
    beq :+
    fail pcode
:
.endmacro

.segment "BSS"
expected: .res 1

.segment "CODE"
_main:
    lda #0
    sta PPU_CTRL
    lda #2
    jsr _bank_chr
    pages 16, 17, 18, 19, 20, 21, 22, 23, 1
    jsr _bank_chr_get
    cmp #2
    beq :+
    fail 2
:
    lda #1
    jsr _mmc3_chr_invert
    pages 20, 21, 22, 23, 16, 17, 18, 19, 3
    lda #3
    jsr _bank_chr
    pages 24, 25, 26, 27, 28, 29, 30, 31, 4
    jsr _bank_chr_get
    cmp #3
    beq :+
    fail 5
:
    lda #0
    jsr _mmc3_chr_invert
    pages 28, 29, 30, 31, 24, 25, 26, 27, 6
    chr MMC3_CHR_1K_1400, 9
    chr MMC3_CHR_2K_0800, 6
    pages 28, 29, 6, 7, 24, 9, 26, 27, 7
    chr_get MMC3_CHR_1K_1400, 9, 8
    chr_get MMC3_CHR_2K_0800, 6, 9
    jmp _test_pass

expect_page:
    sta expected
    bit PPU_STATUS
    sty PPU_ADDR
    lda #0
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    cmp expected
    bne wrong
    rts
wrong:
    txa
    jmp _test_fail
