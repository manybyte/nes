.include "nes/bank.inc"
.include "nes/mapper_mmc1.inc"
.include "nes/nmi.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail, pusha
.export _main
.export NES_CHR_BANKS: absolute = 4

PPU_CTRL   = $2000
PPU_STATUS = $2002
PPU_ADDR   = $2006
PPU_DATA   = $2007
PAGES      = 8

.segment "CHARS"
.repeat PAGES, page
    .byte page
    .res $0FFF
.endrepeat

.macro fail pcode
    lda #pcode
    jmp _test_fail
.endmacro

.macro pages p0, p1, pcode
    lda #$00
    jsr read_page
    cmp #p0
    beq :+
    fail pcode
:
    lda #$10
    jsr read_page
    cmp #p1
    beq :+
    fail pcode + 1
:
.endmacro

.segment "CODE"
_main:
    lda #0
    sta PPU_CTRL
    lda #5
    jsr _mmc1_chr0
    lda #6
    jsr _mmc1_chr1
    pages 5, 6, 1
    lda #2
    jsr _bank_chr
    pages 4, 5, 3
    jsr _bank_chr_get
    cmp #2
    beq :+
    fail 5
:
    lda #3
    jsr pusha
    lda #7
    jsr _mmc1_chr_frame
    lda #$80
    sta PPU_CTRL
    jsr _nmi_wait
    lda #0
    sta PPU_CTRL
    pages 3, 7, 6
    lda #1
    jsr _mmc1_chr0
    pages 1, 7, 8
    lda #$80
    sta PPU_CTRL
    jsr _nmi_wait
    lda #0
    sta PPU_CTRL
    pages 3, 7, 10
    jmp _test_pass

read_page:
    bit PPU_STATUS
    sta PPU_ADDR
    lda #0
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    rts
