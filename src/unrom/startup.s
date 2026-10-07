.include "../startup.inc"
.import nmi__entry, irq__entry, NES_MAPPER, NES_PRG_BANKS, NES_CHR_BANKS, NES_MIRRORING, NES_WRAM_SHIFT, __NES_BATTERY__
.export sys__reset, sys__header

.segment "RESET"
sys__reset:
    sei
    cld
    ldx #$FF
    txs
    jmp startup__core_1

.segment "VECTORS"
    .addr nmi__entry, sys__reset, irq__entry

NES2_ID         = $08
CHR_RAM_8K_SHIFT = 7

.segment "HEADER"
sys__header:
    .byte "NES", $1A
    .byte <NES_PRG_BANKS
    .byte <NES_CHR_BANKS
    .byte <(((NES_MAPPER & $0F) << 4) | (NES_MIRRORING & 1) | ((NES_MIRRORING & 2) << 2) | (__NES_BATTERY__ << 1))
    .byte <((NES_MAPPER & $F0) | NES2_ID)
    .byte <((NES_MAPPER >> 8) & $0F)
    .byte 0
    .byte <(NES_WRAM_SHIFT * (1 + 15 * __NES_BATTERY__))
    .byte <((NES_CHR_BANKS = 0) * CHR_RAM_8K_SHIFT)
