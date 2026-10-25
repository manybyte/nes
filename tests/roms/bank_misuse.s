.include "nes/bank.inc"
.include "nes/nmi.inc"
.forceimport __STARTUP__
.importzp nmi__ready
.import _test_pass, _test_fail
.export _main

HOME_BANK  = 0
OTHER_BANK = 1
MARKER     = $A5

.segment "BSS"
armed:    .res 1
returned: .res 1

.segment "PRG0"
marker:
    .byte MARKER

switch_from_window:
    lda #OTHER_BANK
    jsr _bank_prg
    lda #1
    sta returned
    rts

.segment "CODE"
_main:
.ifdef HARNESS_AXROM
    jmp windowed
.else
    lda #OTHER_BANK
    jsr _bank_prg
    jsr _bank_prg_get
    pha
    lda #HOME_BANK
    jsr _bank_prg
    pla
    cmp #OTHER_BANK
    beq windowed
    jsr switch_from_window
    lda returned
    bne pass
    lda #1
    jmp _test_fail
pass:
    jmp _test_pass
.endif

windowed:
    lda #<watch
    ldx #>watch
    jsr _nmi_set_hook
    jsr _nmi_wait
    lda #1
    sta armed
    sta nmi__ready
    jsr switch_from_window
    lda #0
    sta armed
    lda #5
    jmp _test_fail

watch:
    lda armed
    bne halted
    rts
halted:
    lda #0
    sta armed
    sta nmi__ready
    ldx #$FF
    txs
    lda returned
    beq not_returned
    lda #2
    jmp _test_fail
not_returned:
    jsr _bank_prg_get
    cmp #HOME_BANK
    beq home
    lda #3
    jmp _test_fail
home:
    lda marker
    cmp #MARKER
    beq mapped
    lda #4
    jmp _test_fail
mapped:
    jmp _test_pass
