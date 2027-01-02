.ifndef NES_HBLANK_INC
NES_HBLANK_INC = 1
.include "nes/raster.inc"
.include "nes/ppu.inc"
.global raster__sync, raster__delay
.global _raster_set, _raster_run, _raster_stop, _raster_marker

RASTER_MARKER_X = 96

; Exact delay before loading the effect registers. The callable loop is
; aligned in RASTER_TIMED.
.macro raster__wait cycles
    .local blocks, initial, pad
    .assert cycles >= 0 .and cycles <> 1, error, "raster events too close"
    .if cycles >= 30
        blocks .set (cycles - 24) / 1284 + 1
        initial .set (cycles - 15 - 4*blocks)/5 - (blocks - 1)*256
        .if initial > 256
            initial .set 256
        .endif
        pad .set cycles - (5*(initial + (blocks - 1)*256) + 4*blocks + 15)
        .if pad = 1
            .if initial = 1
                blocks .set blocks - 1
                initial .set 256
            .else
                initial .set initial - 1
            .endif
            pad .set cycles - (5*(initial + (blocks - 1)*256) + 4*blocks + 15)
        .endif
        .assert blocks > 0 .and blocks <= 255 .and initial > 0 .and initial <= 256, error, "raster delay range"
        ldx #<initial
        ldy #blocks
        jsr raster__delay
    .else
        pad .set cycles
    .endif
    .if pad & 1
        bit $00
        pad .set pad - 3
    .endif
    .repeat pad / 2
        nop
    .endrepeat
.endmacro

; Timing origin is after the sync routine and the fixed success transfer.
; Marker must be sprite zero on anchor line at the given X. Each effect
; targets the HBlank of its specified scanline, before the next scanline.
.macro raster_begin name, anchor, marker_x, region
    .assert anchor >= 1 .and anchor < 240, error, "invalid raster anchor"
    .assert marker_x >= 0 .and marker_x <= 247, error, "invalid marker X"
    .assert region >= SYS_NTSC .and region <= SYS_DENDY, error, "select fixed raster region"
    .export name
    .pushseg
    .segment "RODATA"
name:
    .addr .ident(.concat(.string(name), "_code")), .ident(.concat(.string(name), "_events"))
    .byte region, anchor, marker_x
.ident(.concat(.string(name), "_events")):
    .popseg
    raster__anchor .set anchor
    raster__marker_x .set marker_x
    raster__region .set region
    raster__elapsed .set 0
    raster__previous .set anchor-1
    raster__blank .set 0
    raster__mmc5_chr .set 0
    raster__mmc5_ctrl_ok .set 1
    .proc .ident(.concat(.string(name), "_code"))
    php
    sei
    jsr raster__sync
    bcc failed
    jmp running
failed:
    lda #0
    tax
    plp
    rts
running:
.endmacro

.macro raster__before line, setup
    .local dots, target
    .import NES_RASTER_MMC5_OFFSET
    .assert line + NES_RASTER_MMC5_OFFSET < 240, lderror, "raster scanline outside mapper target range"
    .assert !::raster__blank, error, "rendering-off effect must be last"
    .assert line >= ::raster__anchor .and line > ::raster__previous .and line < 240, error, "raster scanlines must increase"
    .assert ::raster__previous = ::raster__anchor-1 .or line - ::raster__previous >= 3, error, "raster events need three scanlines between them"
    ; Aim the first critical store at dot 260 before the polling uncertainty.
    dots = (line - ::raster__anchor)*341 + 260 - ::raster__marker_x - 2
    .if ::raster__region = ::SYS_PAL
        target = (dots*5 + 15)/16 - 21
    .else
        target = (dots + 2)/3 - 21
    .endif
    raster__wait target - ::raster__elapsed - setup
    ::raster__elapsed .set target
    ::raster__previous .set line
.endmacro

; Immediate full mask or PPUCTRL (including NMI enable). No shadow changes;
; the next ready NMI restores the game's ordinary settings.
.macro raster_mask line, mask
    .assert mask >= 0 .and mask <= 255, error, "invalid PPU mask"
    .pushseg
    .segment "RODATA"
    .byte line, 0, mask, 0, 0, 0
    .popseg
    raster__before line, 6
    lda #mask
    sta PPU_MASK
    .if (mask & $18) = 0
        ::raster__blank .set 1
    .endif
.endmacro

.macro raster_ctrl line, ctrl
.assert ctrl >= $80 .and ctrl <= $FF, error, "raster control must keep NMI enabled"
    .if (ctrl & $20) = 0
        ::raster__mmc5_ctrl_ok .set 0
    .endif
    .import NES_MAPPER
    .assert NES_MAPPER <> 4 .or (ctrl & $38) = $08, lderror, "MMC3 raster events require BG $0000 and 8x8 sprites $1000"
    .pushseg
    .segment "RODATA"
    .byte line, 1, ctrl, 0, 0, 0
    .popseg
    raster__before line, 6
    lda #ctrl
    sta PPU_CTRL
.endmacro

; Full X/Y split. The first two writes set t before the critical final
; scroll/address pair in HBlank. X/Y include the physical nametable index.
.macro raster_scroll line, xp, yp
    .assert xp >= 0 .and xp < 512 .and yp >= 0 .and yp < 480, error, "invalid raster scroll"
    .local hx, ly, lo
    ly = yp .mod 240
    hx = ((xp / 256)*4) + ((yp / 240)*8)
    lo = <(((ly & $F8)*4) | ((xp & $FF)/8))
    .pushseg
    .segment "RODATA"
    .byte line, 2, hx, ly, <xp, lo
    .popseg
    raster__before line, 20
    lda #hx
    sta PPU_ADDR
    lda #ly
    sta PPU_SCROLL
    lda #<xp
    ldx #lo
    sta PPU_SCROLL
    stx PPU_ADDR
    ::raster__elapsed .set ::raster__elapsed + 4
.endmacro

; Prepared four-byte data from raster_scroll_prepare(). Software reads
; directly; native IRQ copies values while arming each event.
.macro raster_scroll_data line, data
    .pushseg
    .segment "RODATA"
    .byte line, 4
    .addr data
    .byte 0, 0
    .popseg
    raster__before line, 28
    lda a:data
    sta PPU_ADDR
    lda a:data+1
    sta PPU_SCROLL
    lda a:data+2
    ldx a:data+3
    sta PPU_SCROLL
    stx PPU_ADDR
    ::raster__elapsed .set ::raster__elapsed + 4
.endmacro

; Mapper 30's CHR latch is a packed PRG/CHR/mirroring value. Compose
; the packed value and shadow before the single conflict-safe HBlank store.
.macro raster_chr_m30 line, bank
    .import NES_MAPPER, NES_MIRRORING, NES_CHR_RAM_SHIFT
    .importzp bank__reg, m30__chr
    .import bank__conflict
    .forceimport bank__restore
    .assert NES_MAPPER = 30, lderror, "raster_chr_m30 requires Mapper 30"
    .assert bank >= 0 .and bank <= 3, error, "invalid M30 CHR bank"
    .assert bank < (1 << (NES_CHR_RAM_SHIFT - 7)), lderror, "M30 raster CHR bank outside RAM"
    .assert NES_MIRRORING <> 3 .or bank <> 3, lderror, "M30 four-screen nametable bank is reserved"
    .pushseg
    .segment "RODATA"
    .byte line, 3, bank, 0, 0, 0
    .popseg
    raster__before line, 23
    lda #(bank*32)
    sta m30__chr
    lda bank__reg
    and #$9F
    ora m30__chr
    tax
    sta bank__reg
    sta bank__conflict,x
.endmacro

; Native MMC3 register (0/1 select a 2KiB pair, 2–5 select 1KiB).
.macro raster_chr_mmc3 line, reg, bank
    .import NES_MAPPER, NES_CHR_BANKS, NES_CHR_RAM_SHIFT
    .assert NES_MAPPER = 4, lderror, "raster_chr_mmc3 requires MMC3"
    .assert reg >= 0 .and reg < 6 .and bank >= 0 .and bank < 256, error, "invalid MMC3 CHR mapping"
    .assert (reg >= 2) .or (bank & 1) = 0, error, "MMC3 2KiB mappings require an even bank"
    .assert (NES_CHR_BANKS <> 0 .and bank < NES_CHR_BANKS*8) .or (NES_CHR_BANKS = 0 .and bank < (1 << (NES_CHR_RAM_SHIFT - 4))), lderror, "MMC3 raster CHR bank outside backing store"
    .pushseg
    .segment "RODATA"
    .byte line, 5, reg, bank, 0, 0
    .popseg
    raster__before line, 0
.endmacro

; Native MMC5 background 1KiB register, requiring explicit CHR mode 3
; and 8x16 sprites. The selected bank includes the upper two bits.
.macro raster_chr_mmc5_bg line, slot, bank
    .import NES_MAPPER, NES_CHR_BANKS
    .assert NES_MAPPER = 5, lderror, "raster_chr_mmc5_bg requires MMC5"
    .assert slot >= 0 .and slot < 4 .and bank >= 0 .and bank < 1024, error, "invalid MMC5 CHR mapping"
    .assert bank < NES_CHR_BANKS*8, lderror, "MMC5 raster CHR bank outside ROM"
    ::raster__mmc5_chr .set 1
    .pushseg
    .segment "RODATA"
    .byte line, 6, slot, <bank, >bank, 0
    .popseg
    raster__before line, 0
.endmacro

.macro raster_end
    .assert ::raster__previous >= ::raster__anchor, error, "empty raster program"
    .assert (::raster__mmc5_chr = 0) .or (::raster__mmc5_ctrl_ok <> 0), error, "MMC5 CHR raster events require 8x16 sprites throughout"
    .pushseg
    .segment "RODATA"
    .byte 0
    .popseg
    lda #1
    ldx #0
    plp
    rts
    .endproc
.endmacro

.endif
