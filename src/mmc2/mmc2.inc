.ifndef NES_LIBRARY
NES_LIBRARY = 1
.endif
.include "nes/bank.inc"
.include "nes/mapper_mmc2.inc"
.include "../mirror.inc"

.import NES_PRG_BANKS, NES_CHR_BANKS
.globalzp bank__prg
.global mmc2__chr, mmc2__mirror, bank__misuse
