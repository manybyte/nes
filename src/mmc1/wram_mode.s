.importzp mmc1__wram
.import mmc1__put_prg, mmc1__put_chr0, mmc1__put_chr1
.export mmc1__wram_mode

WRAM_OFF = $10

.segment "CODE"
mmc1__wram_mode:
    cmp #1
    lda #0
    bcs on
    lda #WRAM_OFF
on:
    eor mmc1__wram
    and #WRAM_OFF
    eor mmc1__wram
    sta mmc1__wram
    jsr mmc1__put_prg
    jsr mmc1__put_chr0
    jmp mmc1__put_chr1
