.include "nes/bank.inc"
.include "nes/nmi.inc"
.forceimport __STARTUP__
.importzp nmi__ready
.import _test_pass, _test_fail
.export _main

FRAMES    = 120
LOOP_MARK = $B1
HOOK_MARK = $B2
SLED      = 255

.ifdef HARNESS_NROM
LOOP_BANK = 0
HOOK_BANK = 0
SEEN      = LOOP_MARK
.elseif .defined(HARNESS_MMC3)
LOOP_BANK = 2
HOOK_BANK = 4
SEEN      = HOOK_MARK
.else
LOOP_BANK = 1
HOOK_BANK = 2
SEEN      = HOOK_MARK
.endif

.segment "BSS"
frames: .res 1
hooks:  .res 1
seen:   .res 1

.ifdef HARNESS_NROM
.segment "PRG0"
.else
.segment .sprintf("PRG%d", LOOP_BANK)
.endif
loop_mark:
    .byte LOOP_MARK

run_banked:
    lda #FRAMES
    sta frames
frame:
    lda #1
    sta nmi__ready
wait:
    lda loop_mark
    cmp #LOOP_MARK
    bne marker_lost
    lda nmi__ready
    bne wait
    jsr _bank_prg_get
    cmp #LOOP_BANK
    bne shadow_lost
    dec frames
    bne frame
    lda #0
    rts
marker_lost:
    lda #1
    rts
shadow_lost:
    lda #2
    rts
run_end:

.ifdef HARNESS_NROM
hook_mark = loop_mark
.else
.segment .sprintf("PRG%d", HOOK_BANK)
hook_mark:
    .byte HOOK_MARK
.ifdef HARNESS_AXROM
hook_read:
    lda hook_mark
    sta seen
    rts
.endif
sled:
    .repeat SLED
    nop
    .endrepeat
    jmp wrong_bank
.assert run_end <= sled + SLED, lderror, "run_banked must sit inside the sled"
.endif

.segment "CODE"
_main:
.ifndef HARNESS_AXROM
    lda #LOOP_BANK
    jsr _bank_prg
.endif
    jsr _nmi_wait
    lda #0
    sta hooks
    sta seen
    lda #<switcher
    ldx #>switcher
    jsr _nmi_set_hook
.ifdef HARNESS_AXROM
    farjsr .bank(run_banked), run_banked
.else
    jsr run_banked
.endif
    cmp #0
    beq ran
    jmp _test_fail
ran:
    jsr _bank_prg_get
.ifdef HARNESS_AXROM
    cmp #0
.else
    cmp #LOOP_BANK
.endif
    beq kept
    lda #3
    jmp _test_fail
kept:
    lda seen
    cmp #SEEN
    beq switched
    lda #4
    jmp _test_fail
switched:
    lda hooks
    cmp #FRAMES
    beq every_frame
    lda #5
    jmp _test_fail
every_frame:
    jmp _test_pass

wrong_bank:
    lda #6
    jmp _test_fail

.ifdef HARNESS_AXROM
switcher:
    farjsr .bank(hook_read), hook_read
    inc hooks
    rts
.else
switcher:
    lda #HOOK_BANK
    jsr _bank_prg
    lda hook_mark
    sta seen
    inc hooks
    rts
.endif
