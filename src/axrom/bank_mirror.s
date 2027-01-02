NES_LIBRARY = 1
.include "nes/bank.inc"
.importzp bank__reg
.import bank__conflict
.export _bank_mirror

.segment "CODE"
_bank_mirror:
    cmp #BANK_MIRROR_LOW
    bcc done                    ; V/H lacks on AxROM: one-screen is all it has
    and #1                      ; LOW -> 0, HIGH -> 1
    asl a
    asl a
    asl a
    asl a
    eor bank__reg
    and #$10
    eor bank__reg               ; screen bit from the mode, bank bits kept
    sta bank__reg
    tax
    sta bank__conflict,x
done:
    rts
