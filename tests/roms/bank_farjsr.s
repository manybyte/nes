.include "nes/bank.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.export _main

.ifdef HARNESS_MMC3
HOME   = 4
.elseif .defined(HARNESS_AXROM)
HOME   = 0
.else
HOME   = 2
.endif
MARKER = $B1

.segment "BSS"
home:  .res 1
peek:  .res 1
depth: .res 1
seen:  .res 4

.segment "RODATA"
expect_jsr:
    .byte $11, $22, $33, MARKER
expect_jmp:
    .byte $77, $88, $99, MARKER

.ifdef HARNESS_NROM
.segment "PRG0"
.elseif .defined(HARNESS_MMC3)
.segment "PRG2"
.else
.segment "PRG1"
.endif
marker:
    .byte MARKER

banked_sub:
    sta seen
    stx seen+1
    sty seen+2
    lda marker
    sta seen+3
    lda #$44
    ldx #$55
    ldy #$66
    rts

banked_jump:
    sta seen
    stx seen+1
    sty seen+2
    lda marker
    sta seen+3
    lda #$AA
    ldx #$BB
    ldy #$CC
.ifdef HARNESS_AXROM
    farjmp .bank(jumped), jumped
.else
    jmp jumped
.endif

.segment "CODE"
_main:
    lda #HOME
    jsr _bank_prg
    jsr _bank_prg_get
    sta home
    lda $8000
    sta peek
    tsx
    stx depth
    lda #$11
    ldx #$22
    ldy #$33
    farjsr .bank(banked_sub), banked_sub
    cmp #$44
    bne fail_1
    cpx #$55
    bne fail_1
    cpy #$66
    bne fail_1
    tsx
    cpx depth
    bne fail_2
    ldx #3
jsr_seen:
    lda seen,x
    cmp expect_jsr,x
    bne fail_3
    dex
    bpl jsr_seen
    jsr _bank_prg_get
    cmp home
    bne fail_4
    lda $8000
    cmp peek
    bne fail_4
    lda #$77
    ldx #$88
    ldy #$99
    farjmp .bank(banked_jump), banked_jump

jumped:
    cmp #$AA
    bne fail_5
    cpx #$BB
    bne fail_5
    cpy #$CC
    bne fail_5
    ldx #3
jmp_seen:
    lda seen,x
    cmp expect_jmp,x
    bne fail_6
    dex
    bpl jmp_seen
    jsr _bank_prg_get
.ifdef HARNESS_AXROM
    cmp #0
.else
    cmp #<.bank(banked_jump)
.endif
    bne fail_7
    jmp _test_pass

fail_1:
    lda #1
    jmp _test_fail
fail_2:
    lda #2
    jmp _test_fail
fail_3:
    lda #3
    jmp _test_fail
fail_4:
    lda #4
    jmp _test_fail
fail_5:
    lda #5
    jmp _test_fail
fail_6:
    lda #6
    jmp _test_fail
fail_7:
    lda #7
    jmp _test_fail
