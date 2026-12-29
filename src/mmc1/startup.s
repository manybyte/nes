.include "../startup.inc"
.import nmi__entry, irq__entry
.export sys__reset

STUB_BANKS = 31
FIXED_COPY = 15

.macro reset_code
    sei
    cld
    ldx #$FF
    txs
    lda #$80
    sta $8000
    jmp startup__core_1
.endmacro

.segment "RESET"
sys__reset:
    reset_code

.segment "VECTORS"
    .addr nmi__entry, sys__reset, irq__entry

.repeat STUB_BANKS, bank
.if bank <> FIXED_COPY
.segment .sprintf("STUB%d", bank)
    reset_code
.segment .sprintf("VECTORS%d", bank)
    .addr sys__reset, sys__reset, sys__reset
.endif
.endrepeat

    cartridge_header_saves
    board_layout 1, .bank(sys__reset) + 1, 16, BOARD_DPCM | BOARD_MIRROR | (BOARD_CHR_SWITCH * (NES_CHR_BANKS > 1))
