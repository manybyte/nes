.include "nes/chr.inc"
.include "nes/ppu.inc"
.include "nes/nmi.inc"
.include "nes/irq.inc"
.forceimport __STARTUP__
.importzp nmi__ready, nmi__frames
.export _main, _result, ProbeChrInterrupt

.bss
_result: .res 1
armed:   .res 1
point:   .res 1
mode:    .res 1
seen:    .res 1
hooked:  .res 1
paused:  .res 1
.code

.macro expect value, code
    cmp #value
    beq :+
    lda #code
    jmp fail
:
.endmacro

; Only the graphics owner writes CHR. Interrupt hooks exercise PRG
; and data banking at a precisely selected instruction boundary.
ProbeChrInterrupt:
    cmp armed
    bne @done
    lda #0
    sta armed
    lda #1
    sta paused
    lda mode
    cmp #2
    bne @nmi
    brk
    nop
    jmp @finish
@nmi:
    sta nmi__ready
    lda nmi__frames
@wait:
    cmp nmi__frames
    beq @wait
@finish:
    lda #0
    sta paused
    inc seen
@done:
    rts

Hook:
    lda paused
    beq @done
    lda #2
    jsr _bank_prg
    lda #3
    jsr _bank_data
    inc hooked
@done:
    rts

_main:
    lda #<Hook
    ldx #>Hook
    jsr _irq_set_hook
    lda #<Hook
    ldx #>Hook
    jsr _nmi_set_hook
    lda #0
    sta PPU_CTRL
.if TEST_MAPPER = 5
    lda #CHR_MODE_1K
    jsr _mmc5_chr_mode
    expect 1, 1
.endif
    lda #2
    sta mode
    lda #1
    sta point
test:
    lda #0
    sta seen
    sta hooked
    lda point
    sta armed
.if TEST_MAPPER = 5
    lda #2
    ldx #1
    ldy #0
    jsr chr__map_1k
    expect 1, 2
    ldx #0
    jsr ReadPage
    expect 2, 3
    lda PPU_DATA
    expect 1, 4
.else
    lda #2
    ldx #0
    ldy #1
    jsr chr__map_4k
    expect 1, 2
    ldx #$10
    jsr ReadPage
    expect 8, 3
    ldx #$1c
    jsr ReadPage
    expect 11, 4
.endif
    lda seen
    expect 1, 5
    lda mode
    beq :+
    lda #1
:
    cmp hooked
    beq :+
    lda #6
    jmp fail
:
    jsr _bank_prg_get
    expect 0, 7
    jsr _bank_data_get
    expect 1, 8
.if TEST_MAPPER = 4
    inc point
    lda point
    cmp #3
    beq :+
    jmp test
:
    lda #1
    sta point
.endif
    dec mode
    bmi pass
    lda mode
    cmp #1
    bne :+
    lda #PPU_CTRL_NMI
    sta PPU_CTRL
:
    jmp test
pass:
    lda #$50
fail:
    sta _result
:
    jmp :-
ReadPage:
    bit PPU_STATUS
    stx PPU_ADDR
    lda #0
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    rts
