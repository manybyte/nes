.ifndef NES_MAPPER_AXROM_INC
NES_MAPPER_AXROM_INC = 1

.include "nes/sys.inc"

AXROM_SCREEN_LOW  = 0
AXROM_SCREEN_HIGH = 1

.global _axrom_screen
.global _axrom_screen_get

.endif
