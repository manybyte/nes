.include "nes/bank.inc"
.include "nes/nmi.inc"
.include "nes/mapper_axrom.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.export _main

PPU_CTRL   = $2000
PPU_STATUS = $2002
PPU_ADDR   = $2006
PPU_DATA   = $2007

.segment "BSS"
did: .res 1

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

.segment "CODE"
_main:
    jsr _bank_prg_get
    expect_a 0, 1
    jsr _axrom_screen_get
    expect_a AXROM_SCREEN_LOW, 2
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_LOW, 3

    lda #AXROM_SCREEN_HIGH
    jsr _axrom_screen
    jsr _axrom_screen_get
    expect_a AXROM_SCREEN_HIGH, 4
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_HIGH, 5
    jsr _bank_prg_get
    expect_a 0, 6

    lda #BANK_MIRROR_LOW
    jsr _bank_mirror
    jsr _axrom_screen_get
    expect_a AXROM_SCREEN_LOW, 7

    lda #BANK_MIRROR_V
    jsr _bank_mirror
    jsr _bank_mirror_get
    expect_a BANK_MIRROR_LOW, 8
    lda #BANK_MIRROR_H
    jsr _bank_mirror
    jsr _axrom_screen_get
    expect_a AXROM_SCREEN_LOW, 9

    ; The hardware page really switches: one byte per page at $2000.
    lda #$A5
    jsr write_2000              ; under LOW
    lda #AXROM_SCREEN_HIGH
    jsr _axrom_screen
    lda #$5A
    jsr write_2000              ; under HIGH
    jsr read_2000
    expect_a $5A, 10
    lda #AXROM_SCREEN_LOW
    jsr _axrom_screen
    jsr read_2000
    expect_a $A5, 11

    ; A screen change made inside an NMI survives the interrupt's exit.
    lda #<hook
    ldx #>hook
    jsr _nmi_set_hook
    jsr _nmi_wait
    jsr _nmi_wait
    jsr _axrom_screen_get
    expect_a AXROM_SCREEN_HIGH, 12
    jsr read_2000
    expect_a $5A, 13
    jmp _test_pass

hook:
    lda did
    bne done
    inc did
    lda #AXROM_SCREEN_HIGH
    jsr _axrom_screen
done:
    rts

write_2000:                     ; A = byte; rendering is off
    pha
    bit PPU_STATUS
    lda #$20
    sta PPU_ADDR
    lda #0
    sta PPU_ADDR
    pla
    sta PPU_DATA
    rts

read_2000:                      ; first read feeds the PPU buffer
    bit PPU_STATUS
    lda #$20
    sta PPU_ADDR
    lda #0
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    rts
