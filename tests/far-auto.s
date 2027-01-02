.include "nes/bank.inc"
.include "nes/nmi.inc"
.include "nes/ppu.inc"
.forceimport __STARTUP__
.import SimpleTarget, FixedTarget
.export _main, _result, AutoBegin, AutoEnd, ExplicitBegin, ExplicitEnd, FixedBegin, FixedEnd
.ifdef FLAT
OUTER_BANK = 0
INNER_BANK = 0
.else
OUTER_BANK = 2
    .ifndef INNER_BANK
    INNER_BANK = 4
    .endif
.endif
.ifdef AXROM
FIXED_CALL_BANK = 0
HOOK_BANK = 0
.importzp nmi__ready
.else
FIXED_CALL_BANK = OUTER_BANK
HOOK_BANK = OUTER_BANK
.endif
.macro expect_a value, code
    cmp #value
    beq :+
    lda #code
    jmp fail
:
.endmacro
.macro expect_x value, code
    cpx #value
    beq :+
    lda #code
    jmp fail
:
.endmacro
.macro expect_y value, code
    cpy #value
    beq :+
    lda #code
    jmp fail
:
.endmacro
.macro inner_args
    lda #$34
    ldx #$45
    ldy #$56
.endmacro
.macro inner_result code
    expect_a $91, code
    expect_x $92, code
    expect_y $93, code
.endmacro
.bss
_result: .res 1
hooked: .res 1
.code
_main:
    lda #0
    sta PPU_CTRL              ; measure setup with NMI disabled
    ldx #0
    ldy #0
AutoBegin:
    farjsr SimpleTarget
AutoEnd:
    expect_a $51, 1
    expect_x $62, 1
    expect_y $73, 1
    lda #0
    ldx #0
    ldy #0
ExplicitBegin:
    farjsr OUTER_BANK, SimpleTarget
ExplicitEnd:
    expect_a $51, 2
    expect_x $62, 2
    expect_y $73, 2
.if INNER_BANK = 20
.export CrossAutoBegin, CrossAutoEnd, CrossExplicitBegin, CrossExplicitEnd
    jmp CrossAutoBegin
CrossAutoBegin:
    farjsr CrossTarget
CrossAutoEnd:
    expect_a $51, 24
    expect_x $62, 24
    expect_y $73, 24
    jmp CrossExplicitBegin
CrossExplicitBegin:
    farjsr INNER_BANK, CrossTarget
CrossExplicitEnd:
    expect_a $51, 25
    expect_x $62, 25
    expect_y $73, 25
    jmp FixedBegin
.endif
FixedBegin:
    farjsr FixedTarget
FixedEnd:
    expect_a 0, 3
    jsr LocalTest
    lda #PPU_CTRL_NMI
    sta PPU_CTRL
.ifdef INDEPENDENT
    lda #3
    jsr _bank_data
.endif
    lda #<NmiHook
    ldx #>NmiHook
    jsr _nmi_set_hook
    inner_args
    farjsr OuterTarget
    inner_result 4
    jsr _bank_prg_get
    expect_a 0, 5
    lda #0
    tax
    jsr _nmi_set_hook
    farjsr TailFixed
    expect_a FIXED_CALL_BANK, 6
    jsr _bank_prg_get
    expect_a 0, 7
.ifdef INDEPENDENT
    jsr _bank_data_get
    expect_a 3, 8
.endif
    lda #$50
fail:
    sta _result
:
    jmp :-
; Macro-local bookkeeping must leave enclosing cheap local labels intact.
LocalTest:
    lda #$33
    farjsr @target
    cmp #$34
    bne @failure
    rts
@target:
    clc
    adc #1
    rts
@failure:
    lda #23
    jmp fail
NmiHook:
    jsr _bank_prg_get
    expect_a HOOK_BANK, 9
    inner_args
    farjsr InnerTarget
    inner_result 10
    jsr _bank_prg_get
    expect_a HOOK_BANK, 11
    lda #1
    sta hooked
    rts
.ifdef FLAT
.segment "PRG0"
.else
.segment "PRG2"
.endif
OuterTarget:
    expect_a $34, 12
    expect_x $45, 12
    expect_y $56, 12
    jsr _bank_prg_get
    expect_a OUTER_BANK, 13
    inner_args
    farjsr InnerTarget
    inner_result 14
    jsr _bank_prg_get
    expect_a OUTER_BANK, 15
    farjsr FixedTarget
    expect_a FIXED_CALL_BANK, 16
    jsr _bank_prg_get
    expect_a OUTER_BANK, 17
    lda #$a5
    sta ptr4
    sta ptr4+1
    sta tmp4
    .ifdef AXROM
    ; The NMI core itself runs in bank 0 on AxROM. Publish and wait
    ; without calling unmapped bank-0 code from this bank.
    lda #1
    sta nmi__ready
@wait:
    lda nmi__ready
    bne @wait
    .else
    jsr _nmi_wait
    .endif
    lda ptr4
    expect_a $a5, 18
    lda ptr4+1
    expect_a $a5, 18
    lda tmp4
    expect_a $a5, 18
    lda hooked
    expect_a 1, 19
    jsr _bank_prg_get
    expect_a OUTER_BANK, 20
    inner_args
    farjmp InnerTarget
TailFixed:
    farjmp FixedTarget
.ifndef FLAT
.segment .sprintf("PRG%d", INNER_BANK)
.endif
InnerTarget:
    expect_a $34, 21
    expect_x $45, 21
    expect_y $56, 21
    jsr _bank_prg_get
    expect_a INNER_BANK, 22
    lda #$91
    ldx #$92
    ldy #$93
    rts


.if INNER_BANK = 20
CrossTarget:
    lda #$51
    ldx #$62
    ldy #$73
    rts
.endif
