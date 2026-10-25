.importzp mmc1__chr0, mmc1__chr1
.import mmc1__put_chr0, mmc1__put_chr1, popa
.export _mmc1_chr_frame

.segment "BSS"
frame_chr0: .res 1
frame_chr1: .res 1
frame_on:   .res 1

.segment "NMI_MAP"
    lda frame_on
    beq frame_off
    lda frame_chr0
    sta mmc1__chr0
    jsr mmc1__put_chr0
    lda frame_chr1
    sta mmc1__chr1
    jsr mmc1__put_chr1
frame_off:

.segment "CODE"
_mmc1_chr_frame:
    sta frame_chr1
    jsr popa
    sta frame_chr0
    lda #1
    sta frame_on
    rts
