.ifndef NES_LIBRARY
NES_LIBRARY = 1
.endif
.include "nes/bank.inc"
.include "nes/mapper_m30.inc"
.include "../mirror.inc"

.globalzp bank__reg
.global bank__conflict

; the single register at $8000-$FFFF: PRG in bits 0-4, CHR in bits 5-6, screen in bit 7
PRG_FIELD    = $1F
CHR_FIELD    = $60
SCREEN_FIELD = $80

; SST39SF0x0 JEDEC unlock addresses, in the switchable window
FLASH_UNLOCK_1 = $9555
FLASH_UNLOCK_2 = $AAAA

RAM_ROUTINE_MAX = 128

; Reject fixed bank and addresses outside the switchable window.
.macro flash_target
    .import NES_PRG_BANKS
    cmp #<(NES_PRG_BANKS - 1)
    bcs invalid
    lda ptr1+1
    cmp #$80
    bcc invalid
    cmp #$C0
    bcs invalid
.endmacro
