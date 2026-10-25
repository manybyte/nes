.include "nes/bank.inc"
.include "nes/nmi.inc"
.forceimport __STARTUP__
.importzp nmi__ready
.import _test_pass, _test_fail
.export _main

FRAMES    = 200
MARK      = $C0
LOOP_LOW  = 1
LOOP_HIGH = 4

.repeat LOOP_HIGH + 1, bank
.segment .sprintf("PRG%d", bank)
    .byte MARK + bank
.endrepeat

.segment "BSS"
frames:  .res 1
current: .res 1
hooks:   .res 1

.segment "CODE"
_main:
    lda #0
    sta hooks
    lda #<switcher
    ldx #>switcher
    jsr _nmi_set_hook
.ifdef HARNESS_AXROM
    ; CODE sits in bank 0, so the switch loop would switch itself out;
    ; on AxROM it runs from the RAM copy of the DATA segment instead.
    jmp race_main
.else
    lda #FRAMES
    sta frames
frame:
    lda #1
    sta nmi__ready
spin:
    lda #LOOP_LOW
    sta current
next:
    lda current
    jsr _bank_prg
    lda $8000
    sec
    sbc #MARK
    cmp current
    bne loop_lost
    jsr _bank_prg_get
    cmp current
    bne loop_lost
    lda nmi__ready
    beq framed
    inc current
    lda current
    cmp #LOOP_HIGH + 1
    bne next
    beq spin
framed:
    dec frames
    bne frame
    lda #0
    sta nmi__ready
    lda hooks
    cmp #FRAMES
    beq counted
    lda #3
    jmp _test_fail
counted:
    jmp _test_pass

loop_lost:
    lda #1
    jmp _test_fail
.endif

.ifdef HARNESS_AXROM
.segment "DATA"
race_main:
    lda #FRAMES
    sta frames
frame:
    lda #1
    sta nmi__ready
spin:
    lda #LOOP_LOW
    sta current
next:
    lda current
    jsr _bank_prg
    lda $8000
    sec
    sbc #MARK
    cmp current
    bne ram_lost
    jsr _bank_prg_get
    cmp current
    bne ram_lost
    lda nmi__ready
    beq framed
    inc current
    lda current
    cmp #LOOP_HIGH + 1
    bne next
    beq spin
framed:
    dec frames
    bne frame
    lda #0
    sta nmi__ready
    lda #0
    jsr _bank_prg             ; bank 0 back before jumping to bank-0 code
    lda hooks
    cmp #FRAMES
    beq ram_counted
    lda #3
    jmp _test_fail
ram_counted:
    jmp _test_pass
ram_lost:
    lda #0
    jsr _bank_prg
    lda #1
    jmp _test_fail
.endif

.segment "CODE"
switcher:
    jsr _bank_mirror_get
    jsr _bank_mirror
    inc hooks
    rts
