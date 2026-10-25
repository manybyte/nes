NES_LIBRARY = 1
.include "nes/ppu.inc"
.include "nes/apu.inc"
.importzp c_sp
.importzp ppu__ctrl_shadow, ppu__mask_shadow, nmi__ready
.import copydata, initlib, _main
.import __CSTACK_START__, __CSTACK_SIZE__
.export __STARTUP__: absolute = 1
.export _exit, startup__core_1
.forceimport bank__init
.forceimport nmi__core_4, irq__core_2

OAM_PAGE   = $0200
OAM_ADDR   = $2003
OAM_DMA    = $4014

NES2_ID          = $08
CHR_RAM_8K_SHIFT = 7

.macro cartridge_header pbattery, psubmapper
.import NES_MAPPER, NES_PRG_BANKS, NES_CHR_BANKS, NES_MIRRORING, NES_WRAM_SHIFT
.export sys__header
.segment "HEADER"
sys__header:
    .byte "NES", $1A
    .byte <NES_PRG_BANKS
    .byte <NES_CHR_BANKS
    .byte <(((NES_MAPPER & $0F) << 4) | (NES_MIRRORING & 1) | ((NES_MIRRORING & 2) << 2) | ((pbattery) << 1))
    .byte <((NES_MAPPER & $F0) | NES2_ID)
    .byte <(((NES_MAPPER >> 8) & $0F) | ((psubmapper) << 4))
    .byte 0
    .byte <(NES_WRAM_SHIFT * (1 + 15 * (pbattery)))
    .byte <((NES_CHR_BANKS = 0) * CHR_RAM_8K_SHIFT)
.endmacro

.macro cartridge_header_saves
.import __NES_BATTERY__, __NES_BATTERY_COUNT__, __NES_BATTERY_TABLE__, NES_SUBMAPPER
    cartridge_header __NES_BATTERY__ | (__NES_BATTERY_COUNT__ <> 0) | (0 * <__NES_BATTERY_TABLE__), NES_SUBMAPPER
.endmacro

.segment "STARTUP_CORE_1"
startup__core_1:
    lda #0
    sta PPU_CTRL
    sta PPU_MASK
    sta APU_DMC_CTRL
    sta APU_STATUS
    lda #APU_FRAME_IRQ_OFF
    sta APU_FRAME
    bit PPU_STATUS
vblank_1:
    bit PPU_STATUS
    bpl vblank_1
    lda #0
    tax
clear:
    sta $0000,x
    sta $0100,x
    sta $0200,x
    sta $0300,x
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    inx
    bne clear
    lda #$FF
hide:
    sta OAM_PAGE,x
    inx
    bne hide
    stx OAM_ADDR
    lda #>OAM_PAGE
    sta OAM_DMA
    lda #<(__CSTACK_START__ + __CSTACK_SIZE__)
    sta c_sp
    lda #>(__CSTACK_START__ + __CSTACK_SIZE__)
    sta c_sp+1
    jsr copydata
vblank_2:
    bit PPU_STATUS
    bpl vblank_2

.segment "STARTUP_CORE_2"
    jsr initlib
    lda #PPU_CTRL_NMI
    sta ppu__ctrl_shadow
    sta PPU_CTRL
    jsr _main
_exit:
    lda #0
    sta ppu__mask_shadow
    sta APU_STATUS
    lda #1
    sta nmi__ready
spin:
    jmp spin
