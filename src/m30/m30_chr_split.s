.include "m30.inc"
.import NES_MIRRORING
.forceimport bank__restore  ; NMI_MAP writes into the byte NMI_SAVE pushes
.export _m30_chr_split

.segment "BSS"
m30__split:
    .res 1

.segment "NMI_MAP"
    ; merge the split into the shadow and into the byte NMI_SAVE pushed, so a
    ; register write later in the frame (the C hook, NMI_AUDIO, a far call)
    ; keeps the split bank and NMI_RESTORE leaves it in place
    lda m30__split
    asl a
    asl a
    asl a
    asl a
    asl a
    eor bank__reg
    and #CHR_FIELD
    eor bank__reg
    sta bank__reg
    tsx
    sta $0101,x
    tax
    sta bank__conflict,x

.segment "CODE"
_m30_chr_split:
    and #3
    ldx #<(NES_MIRRORING = 3)
    beq store
    cmp #3
    beq done                ; four-screen: bank 3 holds the nametables; the split stays
store:
    sta m30__split
done:
    rts
