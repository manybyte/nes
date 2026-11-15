.ifndef NES_LIBRARY
NES_LIBRARY = 1
.endif
.include "nes/bank.inc"
.include "nes/mapper_a53.inc"
.include "../mirror.inc"

.globalzp bank__prg, bank__reg
.global a53__put, a53__chr, a53__mirror, a53__page, bank__misuse

REG_CHR   = $00
REG_PRG   = $01
REG_MODE  = $80
REG_OUTER = $81
MODE_BASE = $3C                ; PRG mode 3 (bits 3-2) with 256 KB game size (bits 5-4)
MODE_LOW  = BANK_MIRROR_LOW ^ 2   ; one-screen lower page, as mode bits
