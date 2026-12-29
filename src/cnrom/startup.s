.include "../startup.inc"
.import nmi__entry, irq__entry, __NES_BATTERY__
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

    cartridge_header __NES_BATTERY__, 2  ; AND-type bus conflicts
    board_layout 3, .bank(sys__reset) + 1, 0, BOARD_DPCM | BOARD_CHR_SWITCH

.assert NES_PRG_BANKS = 2, lderror, "CNROM requires 32 KiB fixed PRG"
.assert NES_CHR_BANKS = 4, lderror, "CNROM requires four CHR banks"
.assert NES_MIRRORING <= 1, lderror, "CNROM requires horizontal or vertical mirroring"
.assert NES_WRAM_SHIFT = 0, lderror, "CNROM profile has no WRAM"
.assert __NES_BATTERY__ = 0, lderror, "CNROM profile has no battery"
