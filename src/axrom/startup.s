.include "../startup.inc"
.include "nes/bank.inc"
.import nmi__entry, irq__entry, NES_SUBMAPPER, __NES_BATTERY__
.import bank__saved, bank__scratch, bank__int
.importzp ptr4, tmp4
.export _bank_prg, _bank_prg_get, _bank_far, bank__farjmp, bank__conflict

AXROM_BANKS = 8
FRAME_NMI   = 0
FRAME_IRQ   = 1

; The whole 32 KB window switches, so the vectors, the register writes and
; every call that maps a bank must sit at the same address in all eight
; banks: one macro, expanded once per bank into STUB0-STUB7, with labels
; only in bank 0's expansion. The library build compares every bank's
; $FF00-$FFFF against bank 0's.
;
; Interrupt entry saves the caller's register (bank bits 0-2, screen bit 4)
; in bank__saved, maps bank 0 keeping the screen, and plants a fake interrupt
; frame that points the shared core's rti at stub_int_exit; the exit maps the
; saved bank back and returns through the original frame.
.macro axrom_stub plabels
.local enter, to_irq, switch, misuse
.if plabels
stub_reset:
.endif
    sei
    cld
    ldx #$FF
    txs
    lda #0
    sta bank__conflict          ; bank 0; the ROM byte there is 0, so no bus conflict
    jmp startup__core_1

.if plabels
stub_nmi:
.endif
    pha
    lda #FRAME_NMI
    beq enter
.if plabels
stub_irq:
.endif
    pha
    lda #FRAME_IRQ
enter:
    sty bank__scratch+1
    stx bank__scratch+2
    sta bank__int
    tay
    lda bank__reg
    sta bank__saved,y
    and #$10
    sta bank__reg
    tax
    sta a:bank__conflict,x        ; map bank 0, screen kept
    pla
    sta bank__scratch             ; the interrupted code's A
    lda #>stub_int_exit
    pha
    lda #<stub_int_exit
    pha
    php                           ; P slot of the fake frame: I is set, as on interrupt entry
    ldx bank__scratch+2
    ldy bank__scratch+1
    lda bank__int
    bne to_irq
    lda bank__scratch
    jmp nmi__entry
to_irq:
    lda bank__scratch
    jmp irq__entry

.if plabels
stub_int_exit:
.endif
    sta bank__scratch
    stx bank__scratch+3
    ldx bank__int
    lda bank__saved,x
    eor bank__reg
    and #$07
    eor bank__reg               ; saved bank, current screen
    sta bank__reg
    tax
    sta a:bank__conflict,x        ; map the interrupted code's bank back
    lda bank__scratch
    ldx bank__scratch+3
    rti

.if plabels
_bank_prg:
.endif
    tsx
    pha
    lda $0102,x                 ; caller's return-address high byte
    bpl switch                  ; RAM caller: the switch cannot strand it
    cmp #$FF
    beq switch                  ; stub caller: identical bytes in every bank
    pla
    pha
    eor bank__reg
    and #$07
    bne misuse                  ; would switch the caller's own bank away
switch:
    pla
    eor bank__reg
    and #$07
    eor bank__reg               ; bank bits from A, screen bit kept
    sta bank__reg
    tax
    sta a:bank__conflict,x
    rts

.if plabels
bank__conflict:
.endif
    .byte 0, 1, 2, 3, 4, 5, 6, 7
.if plabels
_bank_prg_get:
.endif
    lda bank__reg
    and #$07                    ; the bank alone, without the screen bit
    ldx #0
    rts
    nop                         ; keeps the conflict-table halves $10 apart
.if plabels
bank__conflict_hi:
.endif
    .byte $10, $11, $12, $13, $14, $15, $16, $17
.if plabels
bank__misuse:
.endif
misuse:
    jmp misuse

.if plabels
_bank_far:
.endif
    pha
    pha
    txa
    pha
    tsx
    lda bank__reg
    sta $0103,x
    pla
    tax
    pla
    jsr bank__farjmp
    pha
    txa
    pha
    tsx
    lda $0103,x
    jsr _bank_prg
    tsx
    lda $0102,x
    sta $0103,x
    pla
    tax
    pla
    pla
    rts

.if plabels
bank__farjmp:
.endif
    pha
    txa
    pha
    lda tmp4
    jsr _bank_prg
    pla
    tax
    pla
    jmp (ptr4)

.if plabels
.assert bank__conflict_hi - bank__conflict = $10, lderror, "axrom conflict-table halves must sit $10 apart"
.assert * <= $FFFA, lderror, "axrom stub over 250 bytes"
.endif
.endmacro

.repeat AXROM_BANKS, bank
.segment .sprintf("STUB%d", bank)
    axrom_stub (bank = 0)
.segment .sprintf("VECTORS%d", bank)
    .addr stub_nmi, stub_reset, stub_irq
.endrepeat

    cartridge_header __NES_BATTERY__, NES_SUBMAPPER
