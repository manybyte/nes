.ifndef NES_WRAM_INC
NES_WRAM_INC = 1
.include "nes/sys.inc"

WRAM_NONE     = 0
WRAM_VOLATILE = 1
WRAM_BATTERY  = 2
WRAM_SIZE     = $2000

; Physical banks at $6000. Enable takes bank in A.
.global _wram_kind, _wram_banks, _wram_enable, _wram_disable
; Bank, offset and buffer on C stack, length in A/X. Mainline only.
; Buffers in $0200..$07FF or write sources in PRG ROM. Only nonempty
; in-bank requests are accepted. WRAM disabled on success where supported (always mapped on MMC4).
.global _wram_read, _wram_write

.endif
