.ifndef NES_MAPPER_MMC4_INC
NES_MAPPER_MMC4_INC = 1

; Raw mapping writes invalidate the related bank API shadows.
MMC4_PRG_BANK     = $A000
MMC4_CHR_LOW_FD   = $B000
MMC4_CHR_LOW_FE   = $C000
MMC4_CHR_HIGH_FD  = $D000
MMC4_CHR_HIGH_FE  = $E000
MMC4_MIRROR       = $F000

MMC4_WRAM = $6000

.endif
