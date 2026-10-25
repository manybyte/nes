.ifndef NES_MAPPER_MMC1_INC
NES_MAPPER_MMC1_INC = 1

.include "nes/sys.inc"

MMC1_MIRROR_LOW    = $00
MMC1_MIRROR_HIGH   = $01
MMC1_MIRROR_V      = $02
MMC1_MIRROR_H      = $03
MMC1_PRG_32K       = $00
MMC1_PRG_FIX_FIRST = $08
MMC1_PRG_FIX_LAST  = $0C
MMC1_CHR_8K        = $00
MMC1_CHR_4K        = $10

.global _mmc1_control
.global _mmc1_control_get
.global _mmc1_chr0
.global _mmc1_chr1
.global _mmc1_chr_frame
.global _mmc1_wram
.global _mmc1_wram_bank
.global _mmc1_reset

.endif
