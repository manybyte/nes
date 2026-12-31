.include "../startup.inc"
.include "mmc5.inc"
.import nmi__entry, irq__entry
.export sys__reset

.segment "RESET"
sys__reset:
    sei
    cld
    ldx #$FF
    txs
    ; The reset vector is in the final 8 KiB. Map the fixed 16 KiB
    ; before entering shared startup, which may reside at $C000.
    lda #3
    sta MMC5_PRG_MODE
    lda #<((NES_PRG_BANKS * 2 - 1) | $80)
    sta MMC5_PRG_E000
    sec
    sbc #1
    sta MMC5_PRG_C000
    lda #0
    sta MMC5_IRQ_STATUS
    sta MMC5_PCM_CONTROL
    sta MMC5_AUDIO_STATUS
    sta MMC5_RAM_PROTECT1
    sta MMC5_RAM_PROTECT2
    jmp startup__core_1

.segment "VECTORS"
    .addr nmi__entry, sys__reset, irq__entry

    cartridge_header_saves
    board_layout 5, (.bank(sys__reset) / 2) + 1, 8, BOARD_DPCM | BOARD_DATA_WINDOW | BOARD_IRQ | BOARD_MIRROR | (BOARD_CHR_SWITCH * (NES_CHR_BANKS > 1))

.assert NES_MIRRORING <= 1, lderror, "MMC5 header requires horizontal or vertical mirroring"
.assert NES_CHR_BANKS >= 1 && NES_CHR_BANKS <= 128, lderror, "MMC5 requires 8 KiB to 1 MiB CHR-ROM"
.assert NES_WRAM_SHIFT = 0 || (NES_WRAM_SHIFT >= 7 && NES_WRAM_SHIFT <= 11), lderror, "unsupported MMC5 WRAM size"
