.include "../startup.inc"
.include "nes/bank.inc"
.import nmi__entry, irq__entry, NES_SUBMAPPER, __NES_BATTERY__
.import bank__saved, bank__scratch
.importzp ptr4, tmp4
.export _bank_prg, _bank_prg_get, _bank_far, bank__farjmp, bank__conflict

AXROM_BANKS = 8
FRAME_NMI   = 0
FRAME_IRQ   = 1

; The whole 32 KB window switches, so the register writes and every call
; that maps a bank must sit at the same address in all eight banks: one
; macro, expanded once per bank into STUB0-STUB7, with labels only in bank
; 0's expansion. The library build compares every bank's $FF00-$FFF9
; against bank 0's.
;
; Bank 0's NMI and IRQ vectors go straight to the shared core: code running
; there already has bank 0 mapped, and nmi_wait runs there, so a frame's
; vblank work pays nothing for the stub. The other banks' vectors enter
; through it: the entry saves the caller's register (bank bits 0-2, screen
; bit 4) in its own bank__saved slot, maps bank 0 keeping the screen, and
; plants a fake interrupt frame that points the shared core's rti at the
; exit; the exit maps the saved bank back and returns through the original
; frame. NMI and IRQ keep separate slots, since an NMI can land in the IRQ's
; entry or exit.
.macro axrom_int pframe, pentry, pexit
.local screen1, frame
    pha
    lda bank__reg
    sta bank__saved+pframe
    and #$10
    bne screen1
    sta bank__conflict          ; bank 0, screen 0
    beq frame
screen1:
    sta bank__conflict_hi       ; bank 0, screen 1
frame:
    lda #>pexit
    pha
    lda #<pexit
    pha
    php                         ; P slot of the fake frame: I is set, as on interrupt entry
    jmp pentry
.endmacro

.macro axrom_int_exit pframe
    stx bank__scratch+pframe
    lda bank__saved+pframe
    eor bank__reg
    and #$07
    eor bank__reg               ; saved bank, current screen
    sta bank__reg
    tax
    sta a:bank__conflict,x      ; map the interrupted code's bank back
    ldx bank__scratch+pframe
    pla
    rti
.endmacro

.macro axrom_stub plabels
.local switch, misuse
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
    axrom_int FRAME_NMI, nmi__entry, stub_nmi_exit
.if plabels
stub_irq:
.endif
    axrom_int FRAME_IRQ, irq__entry, stub_irq_exit
.if plabels
stub_nmi_exit:
.endif
    axrom_int_exit FRAME_NMI
.if plabels
stub_irq_exit:
.endif
    axrom_int_exit FRAME_IRQ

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
.if bank = 0
    .addr nmi__entry, stub_reset, irq__entry
.else
    .addr stub_nmi, stub_reset, stub_irq
.endif
.endrepeat

    cartridge_header __NES_BATTERY__, NES_SUBMAPPER
    board_layout 7, AXROM_BANKS * 2, 32, BOARD_MIRROR
