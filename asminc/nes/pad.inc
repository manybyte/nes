.ifndef NES_PAD_INC
NES_PAD_INC = 1

.include "nes/sys.inc"

PAD_PORT1 = $4016
PAD_PORT2 = $4017

PAD_A      = $80
PAD_B      = $40
PAD_SELECT = $20
PAD_START  = $10
PAD_UP     = $08
PAD_DOWN   = $04
PAD_LEFT   = $02
PAD_RIGHT  = $01

.global _pad_poll
.global _pad_held
.global _pad_pressed
.global _pad_released

; Ports 0 and 1. Failure leaves previous state/output intact.
.global _pad_poll_bounded, _pad_four_score, _pad_zapper
PAD_ZAPPER_LIGHT   = $08
PAD_ZAPPER_TRIGGER = $10

.endif
