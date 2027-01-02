.include "mmc5.inc"
.include "../chr_native.inc"
.include "nes/ppu.inc"
.import mmc5__mode
.importzp ppu__ctrl_shadow

; size and role are fixed by the linked entry. The window range is
; implicit from the mode; background windows repeat over both halves.
; A/X = bank in mode-sized units, Y = slot.
.macro chr_mmc5_window cfn, native, size, mode, role
    .segment "CODE"
    .if size = 8
        .export cfn := native, native
        native:
    .else
        chr_slot_entry cfn, native
    .endif
    .if size = 8
        chr_range_byte CHR_CAPACITY_KIB / size, invalid
    .else
        chr_range CHR_CAPACITY_KIB / size, invalid
    .endif
    .if size <> 8
        .if role = CHR_ROLE_BACKGROUND
            cpy #(4 / size)
        .else
            cpy #(8 / size)
        .endif
        bcs invalid
    .endif
    .export .ident(.concat(.string(native), "_known"))
.ident(.concat(.string(native), "_known")):
    pha
    .if role = CHR_ROLE_BACKGROUND || role = CHR_ROLE_SPRITE
        lda ppu__ctrl_shadow
        and #PPU_CTRL_SPR_8X16
        beq bad_mode
    .endif
    lda mmc5__chr
    cmp #CHR_BANK_UNKNOWN
    .if mode = 0
        bne mode_ok            ; a legacy whole-bank write resets mode 0
    .else
        bne bad_mode
    .endif
    lda mmc5__mode
    cmp #mode
    bne bad_mode
mode_ok:
    .if size = 8
        .if role = CHR_ROLE_BACKGROUND
            ldy #3
        .else
            ldy #7
        .endif
    .else
        tya
        .repeat 3 - mode
            asl a
        .endrepeat
        ora #(size - 1)
        tay
    .endif
    pla
    stx MMC5_CHR_UPPER
    .if role = CHR_ROLE_BACKGROUND
        sta MMC5_CHR_BACKGROUND,y
    .else
        sta MMC5_CHR_SPRITE,y
    .endif
    .if mode = 0
        lda #0
        sta mmc5__mode
        lda #CHR_BANK_UNKNOWN
        sta mmc5__chr
    .endif
    ; Smaller windows already required the explicit mode and unknown
    ; whole-bank marker, so there is no additional shadow to publish.
    chr_ok
bad_mode:
    pla
invalid:
    chr_bad
.endmacro
