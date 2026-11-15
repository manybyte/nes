.include "a53.inc"
.export bank__restore

; save: the page tracker the CHR/PRG retry loop reads, then the select shadow and both
; user-bank shadows — the tracker must survive the interrupt, or an interrupt that itself
; writes $00/$01 mid-main-write makes the retry compare its own page against itself
.macro save
    lda a53__page
    pha
    lda bank__reg
    pha
    lda bank__prg
    pha
    lda a53__chr
    pha
.endmacro

; restore: rewrite $01 and $00 when the interrupt changed them, each with the
; current page in bit 4, keep the mirroring the interrupt left, and always end
; by writing the saved select to $5000 so an interrupted `sta $8000` lands in
; the caller's register
.macro restore
    .local prg, select
    pla                     ; the CHR bank saved (the NMI_MAP split merges into it)
    and #3
    cmp a53__chr
    beq prg
    sta a53__chr
    lda a53__mirror
    and #1
    asl a
    asl a
    asl a
    asl a
    ora a53__chr
    ldx #REG_CHR
    jsr a53__put
prg:
    pla
    cmp bank__prg
    beq select
    sta bank__prg
    lda a53__mirror
    and #1
    asl a
    asl a
    asl a
    asl a
    ora bank__prg
    ldx #REG_PRG
    jsr a53__put
select:
    pla
    sta bank__reg
    sta $5000
    pla
    sta a53__page              ; the tracker returns to the interrupted write's page
.endmacro

.segment "NMI_SAVE"
    save

.segment "NMI_RESTORE"
    restore

.segment "IRQ_SAVE"
    save

.segment "IRQ_RESTORE"
    restore

.segment "CODE"
bank__restore:
