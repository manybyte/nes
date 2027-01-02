; The test build inserts calls to ProbeInterrupt at selected instruction
; boundaries in the actual mapper source. Trigger an IRQ or wait for NMI.
.include "nes/bank.inc"
.include "nes/nmi.inc"
.include "nes/irq.inc"
.include "nes/ppu.inc"
.forceimport __STARTUP__
.importzp nmi__ready, nmi__frames
.export _main, _result, ProbeInterrupt

.ifdef MMC1
POINTS = 5
.else
.include "nes/mapper_m30.inc"
POINTS = 4
.endif

; The IRQ case runs with NMI disabled; the next two cases use a real
; ready NMI and a lag NMI respectively.
IRQ_MODE = 2
READY_MODE = 1

.bss
_result:   .res 1
armed:     .res 1
paused:    .res 1
point:     .res 1
interrupt_mode: .res 1
on_return: .res 1
seen:      .res 1
hooked:    .res 1
.code

.macro expect value, code
    cmp #value
    beq :+
    lda #code
    jmp fail
:
.endmacro

; A is the injected program point, all CPU registers and flags are
; preserved by the caller. Clear armed before waiting to avoid recursion.
ProbeInterrupt:
    cmp armed
    bne @done
    lda #0
    sta armed
    lda #1
    sta paused
    lda interrupt_mode
    cmp #IRQ_MODE
    bne @nmi
    brk
    nop
    jmp @finished
@nmi:
    sta nmi__ready
    lda nmi__frames
@wait:
    cmp nmi__frames
    beq @wait
@finished:
    lda #0
    sta paused
    inc seen
@done:
    rts

_main:
    lda #<Hook
    ldx #>Hook
    jsr _nmi_set_hook
    lda #<Hook
    ldx #>Hook
    jsr _irq_set_hook
    lda #0
    sta PPU_CTRL
.ifdef MMC1
    lda #2
    jsr _bank_prg
.else
    ; Both nametable pages and CHR banks hold distinct physical markers.
    lda #0
    jsr _m30_screen
    lda #$30
    jsr WritePage
    lda #1
    jsr _m30_screen
    lda #$31
    jsr WritePage
    lda #0
    jsr _bank_chr
    lda #$10
    jsr WriteChr
    lda #1
    jsr _bank_chr
    lda #$11
    jsr WriteChr
    lda #1
    jsr _m30_chr_split
.endif
    lda #IRQ_MODE
    sta interrupt_mode
    lda #1
    sta point
test:
    lda #0
    sta seen
    sta hooked
.ifndef MMC1
    jsr _m30_screen
    lda #0
    jsr _bank_chr
.endif
    lda on_return
    bne :+
    lda point
    sta armed
:
    farjsr Target
    expect $50, 1
    txa
    expect $61, 16
    tya
    expect $72, 17
    lda seen
    expect 1, 2
    lda interrupt_mode
    beq :+
    lda #1
:
    cmp hooked
    beq :+
    lda #3
    jmp fail
:
    jsr _bank_prg_get
.ifdef MMC1
    expect 2, 4
    lda $8000
    expect 2, 5
.else
    expect 0, 4
    jsr VerifyM30
.endif
    inc point
    lda point
    cmp #POINTS+1
    beq :+
    jmp test
:
    lda #1
    sta point
    lda on_return
    eor #1
    sta on_return
    beq :+
    jmp test
:
    dec interrupt_mode
    bmi :+
    lda interrupt_mode
    cmp #READY_MODE
    bne @another
    lda #PPU_CTRL_NMI
    sta PPU_CTRL
@another:
    jmp test
:
    lda #$50
fail:
    sta _result
:
    jmp :-

; Lag frames still run NMI_MAP. Inspect the physical PRG on both kinds
; of NMI, before the C hook has a chance to call a mapper setter.
.segment "NMI_MAP"
    lda paused
    beq @skip
.ifdef MMC1
    jsr _bank_prg_get
    cmp $8000
    beq @skip
    lda #6
    jmp fail
.endif
@skip:

.ifdef MMC1
.segment "IRQ_GAME"
    lda paused
    beq @irq_skip
    jsr _bank_prg_get
    cmp $8000
    beq @irq_skip
    lda #18
    jmp fail
@irq_skip:
.endif

.code
Hook:
    lda paused
    beq @done
    inc hooked
.ifdef MMC1
    ; This must reach physical bank 20 even when the interrupted
    ; transaction has published 20 but has not written either CHR latch.
    farjsr Target
    expect $50, 7
    jsr _bank_prg_get
    cmp $8000
    beq @done
    lda #8
    jmp fail
.else
    lda #1
    jsr _m30_screen
    ; The page persists; temporary CHR and PRG changes must restore.
    lda #2
    jsr _bank_chr
    farjsr Inner
    expect $51, 7
.endif
@done:
    rts

; Also inject during the restoring switch, while the compact trampoline
; is holding the callee's return values in ptr4.
ArmReturn:
    lda on_return
    beq @done
    lda paused
    bne @done
    lda point
    sta armed
@done:
    lda #$50
    ldx #$61
    ldy #$72
    rts

.ifdef MMC1
.segment "PRG2"
    .byte 2
.segment "PRG4"
    .byte 4
    lda #9
    jmp fail
.segment "PRG20"
    .byte 20
Target:
    lda $8000
    expect 20, 10
    jmp ArmReturn
.else
; Rendering is disabled. Read the real CIRAM/CHR-RAM via PPUDATA.
WritePage:
    ldx #$20
    bne WritePpu
WriteChr:
    ldx #0
WritePpu:
    bit PPU_STATUS
    stx PPU_ADDR
    ldx #0
    stx PPU_ADDR
    sta PPU_DATA
    rts
ReadPpu:
    bit PPU_STATUS
    stx PPU_ADDR
    ldx #0
    stx PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    rts
VerifyM30:
    jsr _bank_mirror_get
    ldx interrupt_mode
    beq @mirror_low
    expect BANK_MIRROR_HIGH, 11
    jmp @page
@mirror_low:
    expect BANK_MIRROR_LOW, 11
@page:
    ldx #$20
    jsr ReadPpu
    ldx interrupt_mode
    beq @page_low
    expect $31, 14
    jmp @chr
@page_low:
    expect $30, 14
@chr:
    ; IRQ restores the pre-IRQ CHR0. NMI also publishes CHR1's split.
    lda interrupt_mode
    cmp #IRQ_MODE
    beq @irq_chr
    jsr _bank_chr_get
    expect 1, 12
    lda _bank_shadow
    and #$60
    expect $20, 13
    ldx #0
    jsr ReadPpu
    expect $11, 15
    rts
@irq_chr:
    jsr _bank_chr_get
    expect 0, 12
    lda _bank_shadow
    and #$60
    expect 0, 13
    ldx #0
    jsr ReadPpu
    expect $10, 15
    rts
.segment "PRG2"
Target:
    jmp ArmReturn
.segment "PRG4"
Inner:
    lda #$51
    rts
.endif
