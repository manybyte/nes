.ifndef NES_RASTER_INC
NES_RASTER_INC = 1
.include "nes/sys.inc"

; Return false if unsupported or argument in A exceeds 239.
; MMC3 and MMC5 acknowledge before IRQ_GAME. MMC5 cannot target line zero.
; MMC3 needs BG $0000 and 8x8 sprites $1000.
; at rearms every NMI, next(0) stops this frame, off cancels future frames.
.global _raster_at, _raster_next, _raster_off

.endif
