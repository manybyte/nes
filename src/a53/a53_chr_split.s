.include "a53.inc"
.forceimport bank__restore  ; NMI_MAP writes into the byte NMI_SAVE pushed
.export _a53_chr_split, a53__set_chr_split

.segment "BSS"
a53__split:
    .res 1
a53__frame_commit:
    .res 1                    ; committed CHR field with bit 7 marking a nested publication

.segment "NMI_MAP"
    ; merge the split into the CHR shadow and into the byte NMI_SAVE pushed,
    ; so a register write later in the frame keeps the split bank and
    ; NMI_RESTORE leaves it in place
    lda a53__split
    and #3
    sta a53__chr
    tsx
    sta $0101,x
    ora #$80
    sta a53__frame_commit
    lda a53__mirror
    and #1
    asl a
    asl a
    asl a
    asl a
    ora a53__chr
    ldx #REG_CHR
    jsr a53__put

.segment "CODE"
_a53_chr_split:
    and #3
a53__set_chr_split:
    sta a53__split
    rts

; The optional fragments bracket the regular IRQ bank save/restore.
; Only a nested NMI publication supersedes the saved CHR field.
.segment "IRQ_FRAME_SAVE"
    lsr a53__frame_commit     ; clear bit 7 atomically; old bank bits are irrelevant
.segment "IRQ_FRAME_RESTORE"
    lda a53__frame_commit
    bpl done_frame
    and #3
    tay
    ; Keep the selector and its in-flight page tracker that the
    ; normal IRQ restore just returned to the interrupted caller.
    lda a53__page
    pha
    lda bank__reg
    pha
    tya
repair:
    jsr _bank_chr
    lda a53__frame_commit
    and #3
    cmp a53__chr
    bne repair
    pla
    sta bank__reg
    sta $5000
    pla
    sta a53__page
done_frame:
