.include "m30.inc"
.import NES_MIRRORING
.forceimport bank__restore  ; NMI_MAP writes into the byte NMI_SAVE pushes
.importzp m30__chr
.import m30__nmi_apply_current, m30__apply_current
.export _m30_chr_split, m30__set_chr_split

.segment "BSS"
m30__split:
    .res 1
m30__frame_commit:
    .res 1                    ; committed CHR field with bit 7 marking a nested publication

.segment "NMI_MAP"
    ; Publish the split field and the saved CHR bits so later writes
    ; compose the new bank and NMI_RESTORE leaves it in place.
    lda m30__split
    asl a
    asl a
    asl a
    asl a
    asl a
    sta m30__chr
    ora #$80
    sta m30__frame_commit
    tsx
    lda $0101,x
    and #PRG_FIELD
    ora m30__chr
    sta $0101,x
    jsr m30__nmi_apply_current

.segment "CODE"
_m30_chr_split:
    and #3
    ldx #<(NES_MIRRORING = 3)
    beq m30__set_chr_split
    cmp #3
    beq done                ; four-screen: bank 3 holds the nametables; the split stays
m30__set_chr_split:
    sta m30__split
done:
    rts

; The optional fragments bracket the regular IRQ bank save/restore.
; Only a nested NMI publication supersedes the saved CHR field.
.segment "IRQ_FRAME_SAVE"
    lsr m30__frame_commit     ; clear bit 7 atomically; old bank bits are irrelevant
.segment "IRQ_FRAME_RESTORE"
    lda m30__frame_commit
    bpl done_frame
    and #CHR_FIELD
repair:
    sta m30__chr
    jsr m30__apply_current
    ; NMI may publish again during the repair. The regular setter
    ; retries latch writes; this check also covers an old bank load.
    lda m30__frame_commit
    and #CHR_FIELD
    cmp m30__chr
    bne repair
done_frame:
