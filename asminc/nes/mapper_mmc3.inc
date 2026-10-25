.ifndef NES_MAPPER_MMC3_INC
NES_MAPPER_MMC3_INC = 1

.include "nes/sys.inc"

MMC3_CHR_2K_0000   = 0
MMC3_CHR_2K_0800   = 1
MMC3_CHR_1K_1000   = 2
MMC3_CHR_1K_1400   = 3
MMC3_CHR_1K_1800   = 4
MMC3_CHR_1K_1C00   = 5
MMC3_WRAM_OFF      = $00
MMC3_WRAM_ON       = $80
MMC3_WRAM_READONLY = $C0

.global _mmc3_chr
.global _mmc3_chr_get
.global _mmc3_chr_invert
.global _mmc3_wram
.global _mmc3_irq_at
.global _mmc3_irq_next
.global _mmc3_irq_off
.global _mmc3_irq_ack
; X = register, A = bank: mmc3_chr for slot code, which may not touch the C stack
.global mmc3__set_chr

.endif
