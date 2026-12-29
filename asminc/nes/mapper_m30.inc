.ifndef NES_MAPPER_M30_INC
NES_MAPPER_M30_INC = 1

.include "nes/sys.inc"

M30_SCREEN_LOW  = 0
M30_SCREEN_HIGH = 1
M30_SECTOR_SIZE = $1000

.global _m30_chr
.global _m30_screen
.global _m30_chr_split
.global _m30_flash_id
; Reserve storage first. Only banks 0..30 and $8000..$BFFF, one 4 KiB sector.
; Writes require all destination bytes to be erased ($FF).
.global _m30_flash_erase
.global _m30_flash_write

.endif
