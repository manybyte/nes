.include "../startup.inc"
.include "mmc2.inc"
.import nmi__entry, irq__entry, __NES_BATTERY__, NES_SUBMAPPER
.export sys__reset

.segment "RESET"
sys__reset:
    sei
    cld
    ldx #$FF
    txs
    jmp startup__core_1

.segment "VECTORS"
    .addr nmi__entry, sys__reset, irq__entry

    cartridge_header 0, NES_SUBMAPPER
    board_layout 9, (.bank(sys__reset) + 3) / 2, 8, BOARD_DPCM | BOARD_MIRROR | (BOARD_CHR_SWITCH * (NES_CHR_BANKS > 1))

.assert NES_PRG_BANKS = 8, lderror, "MMC2 profile requires 128 KiB PRG-ROM"
.assert NES_CHR_BANKS >= 1 && NES_CHR_BANKS <= 16, lderror, "MMC2 requires 8-128 KiB CHR-ROM"
.assert NES_MIRRORING <= 1, lderror, "MMC2 header requires horizontal or vertical mirroring"
.assert NES_WRAM_SHIFT = 0, lderror, "MMC2 has no WRAM"
.assert __NES_BATTERY__ = 0, lderror, "MMC2 has no battery-backed WRAM"
