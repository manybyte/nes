.include "nes/bank.inc"
.include "nes/ppu.inc"
.include "nes/nmi.inc"
.include "nes/irq.inc"
.include "nes/mapper_mmc3.inc"
.forceimport __STARTUP__
.importzp nmi__frames
.import _test_pass, _test_fail
.export _main
.export NES_CHR_BANKS: absolute = 2

FRAMES     = 120
MARK       = $D0
FIRST_LINE = 16
EVERY      = 8
PAGES      = 16
HOOK_PAGE  = 8

.segment "CHARS"
.repeat PAGES, page
    .byte page
    .res $03FF
.endrepeat

.repeat 8, bank
.segment .sprintf("PRG%d", bank + 2)
    .byte MARK + bank + 2
.endrepeat

.segment "BSS"
frames: .res 1
irqs:   .res 2
page:   .res 1

.segment "IRQ_GAME"
    inc irqs
    bne counted
    inc irqs+1
counted:
    lda page
    clc
    adc #1
    and #7
    sta page
    ora #HOOK_PAGE
    ldx #MMC3_CHR_1K_1000
    jsr mmc3__set_chr
    lda #EVERY
    jsr _mmc3_irq_next

.macro expect pwindow, pbank
    lda pwindow
    cmp #MARK + pbank
    beq :+
    jmp lost
:
.endmacro

.macro switch pcall, pbank, pwindow, pother, potherbank
    lda #pbank
    jsr pcall
    expect pwindow, pbank
    expect pother, potherbank
.endmacro

.segment "CODE"
_main:
    lda #FIRST_LINE
    jsr _mmc3_irq_at
    lda #(PPU_CTRL_NMI | PPU_CTRL_SPR_1000)
    jsr _ppu_set_ctrl
    lda #(PPU_MASK_BG | PPU_MASK_SPR)
    jsr _ppu_set_mask
    jsr _nmi_wait
    lda #9
    jsr _bank_data
    jsr _irq_on
    lda nmi__frames
    clc
    adc #FRAMES
    sta frames
loop:
    switch _bank_prg, 2, $8000, $A000, 9
    switch _bank_data, 3, $A000, $8000, 2
    switch _bank_prg, 4, $8000, $A000, 3
    switch _bank_data, 5, $A000, $8000, 4
    switch _bank_prg, 6, $8000, $A000, 5
    switch _bank_data, 7, $A000, $8000, 6
    switch _bank_prg, 8, $8000, $A000, 7
    switch _bank_data, 9, $A000, $8000, 8
    jsr _bank_prg_get
    cmp #8
    bne lost
    jsr _bank_data_get
    cmp #9
    bne lost
    lda nmi__frames
    cmp frames
    beq ran
    jmp loop
ran:
    jsr _irq_off
    jsr _mmc3_irq_off
    jsr _nmi_wait
    lda #0
    sta PPU_MASK
    lda irqs+1
    bne fired
    lda #2
    jmp _test_fail
fired:
    bit PPU_STATUS
    lda #$10
    sta PPU_ADDR
    lda #$00
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    sta page
    lda #MMC3_CHR_1K_1000
    jsr _mmc3_chr_get
    cmp page
    beq chr_kept
    lda #3
    jmp _test_fail
chr_kept:
    jmp _test_pass

lost:
    jsr _irq_off
    lda #1
    jmp _test_fail
