.ifndef NES_MAPPER_MMC2_INC
NES_MAPPER_MMC2_INC = 1

; Raw mapping writes invalidate the related bank API shadows.
MMC2_PRG_BANK     = $A000
MMC2_CHR_LOW_FD   = $B000
MMC2_CHR_LOW_FE   = $C000
MMC2_CHR_HIGH_FD  = $D000
MMC2_CHR_HIGH_FE  = $E000
MMC2_MIRROR       = $F000

.endif
