.include "m30.inc"
.export _bank_mirror_get

.segment "CODE"
_bank_mirror_get:
    lda #<(NES_MIRRORING = 2)
    bne screen
    lda #<HEADER_MIRROR       ; H/V from the header, FOUR on four-screen boards
    ldx #0
    rts
screen:
    lda bank__reg
    asl a                     ; the screen bit to the carry
    lda #BANK_MIRROR_LOW
    adc #0
    ldx #0
    rts
