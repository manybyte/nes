.include "nes/bank.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.export _main

MARK = $A0

.ifdef HARNESS_NROM

.segment "PRG0"
mark_0:
    .byte MARK

.segment "CODE"
_main:
    lda mark_0
    cmp #MARK
    beq :+
    lda #1
    jmp _test_fail
:
    jmp _test_pass

.elseif .defined(HARNESS_AXROM)

BANKS = HARNESS_PRG_BANKS / 2
PROBE = $8001

.repeat BANKS, bank
.segment .sprintf("PRG%d", bank)
    .byte MARK + bank
    lda $8000
    sta seen
    jsr _bank_prg_get
    sta gotten
    rts
.endrepeat

.segment "BSS"
seen:   .res 1
gotten: .res 1

.macro via_far pbank, pcode
    farjsr pbank, PROBE
    lda seen
    cmp #MARK + pbank
    beq :+
    lda #pcode
    jmp _test_fail
:
    lda gotten
    cmp #pbank
    beq :+
    lda #pcode + 4
    jmp _test_fail
:
    jsr _bank_prg_get
    cmp #0
    beq :+
    lda #pcode + 8
    jmp _test_fail
:
.endmacro

.segment "CODE"
_main:
    .repeat BANKS, bank
    via_far bank, 1
    .endrepeat
    .repeat BANKS, bank
    via_far BANKS - 1 - bank, 2
    .endrepeat
    jmp _test_pass

.else

.ifdef HARNESS_MMC3
BANKS      = HARNESS_PRG_BANKS * 2 - 2
FIXED_COPY = $FF
.else
BANKS      = HARNESS_PRG_BANKS - 1
FIXED_COPY = 15
.endif
LAST = BANKS - 1

.repeat BANKS, bank
.if bank <> FIXED_COPY
.segment .sprintf("PRG%d", bank)
    .byte MARK + bank
.endif
.endrepeat

.macro expect pmark, pcode, pwindow
    lda pwindow
    cmp #pmark
    beq :+
    lda #pcode
    jmp _test_fail
:
.endmacro

.macro via_call pbank, pcode
    lda #pbank
    jsr _bank_prg
    expect MARK + pbank, pcode, $8000
    jsr _bank_prg_get
    cmp #pbank
    beq :+
    lda #pcode + 4
    jmp _test_fail
:
.endmacro

.ifdef HARNESS_MMC3
.macro via_data pbank, pcode
    lda #pbank
    jsr _bank_data
    expect MARK + pbank, pcode, $A000
    jsr _bank_data_get
    cmp #pbank
    beq :+
    lda #pcode + 4
    jmp _test_fail
:
.endmacro
.endif

.ifdef HARNESS_UNROM
.macro via_fixed pbank, pcode
    bank_prg_fixed pbank
    expect MARK + pbank, pcode, $8000
    jsr _bank_prg_get
    cmp #pbank
    beq :+
    lda #pcode + 4
    jmp _test_fail
:
.endmacro
.endif

.segment "CODE"
_main:
    .repeat BANKS, bank
    .if bank <> FIXED_COPY
    via_call bank, 1
    .endif
    .endrepeat
    .repeat BANKS, bank
    .if LAST - bank <> FIXED_COPY
    via_call LAST - bank, 2
    .endif
    .endrepeat
.ifdef HARNESS_MMC3
    .repeat BANKS, bank
    via_data bank, 3
    .endrepeat
    .repeat BANKS, bank
    via_data LAST - bank, 4
    .endrepeat
.endif
.ifdef HARNESS_UNROM
    .repeat HARNESS_PRG_BANKS - 1, bank
    via_fixed bank, 3
    .endrepeat
    .repeat HARNESS_PRG_BANKS - 1, bank
    via_fixed LAST - bank, 4
    .endrepeat
.endif
    jmp _test_pass

.endif
