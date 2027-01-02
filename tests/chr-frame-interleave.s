.include "nes/chr.inc"
.include "nes/ppu.inc"
.include "nes/nmi.inc"
.include "nes/irq.inc"
.forceimport __STARTUP__
.importzp nmi__ready, nmi__frames
.export _main, _result, ProbeChrInterrupt

.bss
_result:  .res 1
point:    .res 1
armed:    .res 1
seen:     .res 1
temporary: .res 1
next_bank: .res 1
ready:     .res 1

.code
; The injected calls preserve registers and flags. Arm before BRK with
; PPU NMI disabled; the specific IRQ instruction boundary enables NMI.
ProbeChrInterrupt:
    cmp armed
    bne done
    lda #0
    sta armed
    lda ready
    sta nmi__ready             ; force a real lag or ready NMI
    lda #PPU_CTRL_NMI
    sta PPU_CTRL
    lda nmi__frames
wait:
    cmp nmi__frames
    beq wait
    lda #0
    sta PPU_CTRL
    inc seen
done:
    rts

Hook:
    lda temporary
    beq :+
    lda #2
    jsr _bank_chr
:
.if FRAME_OWNER
    ; If the NMI already happened, queue a different bank. IRQ restore
    ; must keep the committed bank, rather than use the new request.
    lda point
    cmp #4
    bne :+
    lda #5
    jsr ProbeChrInterrupt
    lda #4
    sta armed
:
    lda seen
    beq :+
    chr_frame 2
    inc next_bank
:
.endif
    rts

; Set/read distinct physical CHR-RAM markers at PPU $0000.
WriteMarker:
    pha
    bit PPU_STATUS
    lda #0
    sta PPU_ADDR
    sta PPU_ADDR
    pla
    sta PPU_DATA
    rts

ReadMarker:
    bit PPU_STATUS
    lda #0
    sta PPU_ADDR
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    rts

.macro expect value, code
    cmp #value
    beq :+
    lda #code
    jmp fail
:
.endmacro

_main:
    lda #0
    sta PPU_CTRL
    sta PPU_MASK
    jsr _bank_chr
    lda #$a0
    jsr WriteMarker
    lda #1
    jsr _bank_chr
    lda #$a1
    jsr WriteMarker
    lda #2
    jsr _bank_chr
    lda #$a2
    jsr WriteMarker
    lda #0
    jsr _bank_chr
    lda #<Hook
    ldx #>Hook
    jsr _irq_set_hook

    ; A temporary IRQ CHR write with no frame publication restores
    ; the caller's bank, even when frame owner code is linked.
    lda #1
    sta temporary
    brk
    nop
    jsr _bank_chr_get
    expect 0, 1
    jsr ReadMarker
    expect $a0, 2

.if FRAME_OWNER
    lda #0
    sta ready
start_round:
    lda #1
    sta point
next:
    lda #0
    sta PPU_CTRL
    jsr _bank_chr
    lda #0
    sta seen
    sta next_bank
    ; Force a temporary IRQ mapping in addition to publication.
    ; This exposes both the stale IRQ frame and selection/store race.
    chr_frame 1
    lda point
    cmp #4
    bne :+
    lda #5
:
    sta armed
    brk
    nop
    lda point
    cmp #4
    bne one_nmi
    lda seen
    expect 2, 12
    jsr _bank_chr_get
    expect 2, 13
    jsr ReadMarker
    expect $a2, 14
    jmp next_point
one_nmi:
    lda seen
    expect 1, 3
    lda armed
    expect 0, 4
    jsr _bank_chr_get
    expect 1, 5
    jsr ReadMarker
    expect $a1, 6
    lda next_bank
    beq next_point
    lda #PPU_CTRL_NMI
    sta PPU_CTRL
    jsr _nmi_wait
    lda #0
    sta PPU_CTRL
    jsr _bank_chr_get
    expect 2, 7
    jsr ReadMarker
    expect $a2, 8
next_point:
    inc point
    lda point
    cmp #5
    beq :+
    jmp next
:
    inc ready
    lda ready
    cmp #2
    beq :+
    jmp start_round
:
.else
    ; Legacy use: the nested lag NMI restores the temporary IRQ CHR;
    ; IRQ then restores the caller's original bank.
    lda #2
    sta armed
    brk
    nop
    lda seen
    expect 1, 9
    jsr _bank_chr_get
    expect 0, 10
    jsr ReadMarker
    expect $a0, 11
.endif
    lda #$50
fail:
    sta _result
:
    jmp :-
