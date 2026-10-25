.importzp bank__reg
.export _axrom_screen_get

.segment "CODE"
_axrom_screen_get:
    lda bank__reg
    lsr a
    lsr a
    lsr a
    lsr a
    and #1
    ldx #0
    rts
