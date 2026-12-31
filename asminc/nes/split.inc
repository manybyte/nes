.ifndef NES_SPLIT_INC
NES_SPLIT_INC = 1

.include "nes/sys.inc"

.global _split_scroll

; X and Y on C stack, total status-read budget in A/X.
; Returns false on timeout without writing scroll or address.
.global _split_scroll_timeout

.endif
