.include "../startup.inc"
.include "mmc4.inc"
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

    cartridge_header_saves
    board_layout 10, .bank(sys__reset) + 1, 16, BOARD_DPCM | BOARD_MIRROR | (BOARD_CHR_SWITCH * (NES_CHR_BANKS > 1))

.assert NES_PRG_BANKS = 16, lderror, "MMC4 profile requires 256 KiB PRG-ROM"
.assert NES_CHR_BANKS >= 1 && NES_CHR_BANKS <= 16, lderror, "MMC4 requires 8-128 KiB CHR-ROM"
.assert NES_MIRRORING <= 1, lderror, "MMC4 header requires horizontal or vertical mirroring"
.assert NES_WRAM_SHIFT = 7, lderror, "MMC4 requires 8 KiB WRAM"
