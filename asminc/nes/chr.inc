.ifndef NES_CHR_INC
NES_CHR_INC = 1
.include "nes/bank.inc"

CHR_BANK_UNKNOWN = $FF
CHR_ROLE_SHARED = 0
CHR_ROLE_BACKGROUND = 1
CHR_ROLE_SPRITE = 2
CHR_MODE_8K = 0
CHR_MODE_4K = 1
CHR_MODE_2K = 2
CHR_MODE_1K = 3

.import NES_MAPPER, NES_CHR_BANKS, NES_CHR_RAM_SHIFT, NES_PRG_BANKS, NES_MIRRORING
.assert NES_MAPPER <> 1 || NES_PRG_BANKS <= 16 || NES_CHR_BANKS = 0, lderror, "MMC1 large PRG layout requires CHR-RAM board wiring"
.assert (NES_MAPPER <> 30 && NES_MAPPER <> 28 && NES_MAPPER <> 7) || NES_CHR_BANKS = 0, lderror, "selected mapper profile requires CHR RAM"
; Capacity in KiB. On MMC1 CHR-RAM boards the other CHR bits control
; PRG half/WRAM, so only bit zero is a CHR bank bit.
chr__physical = NES_CHR_BANKS * 8 + (NES_CHR_BANKS = 0) * ((64 << NES_CHR_RAM_SHIFT) / 1024)
chr__fixed_kib = 8 * (NES_MAPPER = 0 || NES_MAPPER = 2 || NES_MAPPER = 7)
chr__whole_kib = 32 * (NES_MAPPER = 3 || NES_MAPPER = 28 || NES_MAPPER = 30) - 8 * (NES_MAPPER = 30 && NES_MIRRORING = 3)
chr__mmc1_kib = (8 + 120 * (NES_CHR_BANKS <> 0 && NES_PRG_BANKS <= 16)) * (NES_MAPPER = 1)
chr__window_kib = 128 * (NES_MAPPER = 9 || NES_MAPPER = 10) + 256 * (NES_MAPPER = 4) + 1024 * (NES_MAPPER = 5)
chr__hardware = chr__fixed_kib + chr__whole_kib + chr__mmc1_kib + chr__window_kib
CHR_CAPACITY_KIB = chr__physical * (chr__physical < chr__hardware) + chr__hardware * (chr__physical >= chr__hardware)

.global chr__map_8k, chr__map_4k, chr__map_2k, chr__map_1k
.global chr__map_4k_latch, chr__map_sprite_8k
.global chr__map_sprite_4k, chr__map_sprite_2k, chr__map_sprite_1k
.global _chr_get_8k, chr__frame_native
.global chr__map_1k_known, chr__map_2k_known, chr__map_4k_known, chr__map_4k_latch_known
.global chr__map_sprite_1k_known, chr__map_sprite_2k_known, chr__map_sprite_4k_known, chr__map_sprite_8k_known
.global chr__map_bg_1k_known, chr__map_bg_2k_known, chr__map_bg_4k_known, chr__map_bg_8k_known
.global chr__map_bg_8k, chr__map_bg_4k, chr__map_bg_2k, chr__map_bg_1k
.global _mmc5_chr_mode, chr__frame_8k

; Constant whole mapping uses the original 8 KiB setter, with no
; runtime validation or wrapper. Other constant requests use native
; prevalidated window entries (A/X bank, Y slot), which still check
; current topology. Use the checked entries for dynamic values.
.macro chr_map size, address, bank, role
    .if (size) <> 1 && (size) <> 2 && (size) <> 4 && (size) <> 8
        .error "CHR window must be 1, 2, 4 or 8 KiB"
    .endif
    .if (size) = 1 || (size) = 2
        .assert NES_MAPPER = 4 || NES_MAPPER = 5, lderror, "mapper has no 1/2 KiB CHR windows"
    .elseif (size) = 4
        .assert NES_MAPPER = 1 || NES_MAPPER = 4 || NES_MAPPER = 5 || NES_MAPPER = 9 || NES_MAPPER = 10, lderror, "mapper has no 4 KiB CHR windows"
    .endif
    .assert (address) >= 0 && (address) < $2000 && ((address) .mod ((size) * $400)) = 0, lderror, "CHR window address or alignment"
    .assert (bank) >= 0 && (bank) < (CHR_CAPACITY_KIB / (size)), lderror, "CHR bank outside configured capacity"
    .local @role
    .ifblank role
        @role = 0
    .else
        @role = (role)
    .endif
    .if @role < 0 || @role > 2
        .error "invalid CHR role"
    .endif
    .if @role <> 0
        .assert NES_MAPPER = 5, lderror, "independent CHR roles require MMC5"
    .endif
    .if @role = 1
        .assert (address) < $1000 || (size) = 8, lderror, "MMC5 background windows repeat every 4 KiB"
    .endif
    .if (size) = 8 && @role = 0
        lda #<(bank)
        jsr _bank_chr
    .else
        lda #<(bank)
        ldx #>(bank)
        .if (size) <> 8
            ldy #<((address) / ((size) * $400))
        .endif
        .if @role = 1
            jsr .ident(.sprintf("chr__map_bg_%dk_known", (size)))
        .elseif @role = 2
            jsr .ident(.sprintf("chr__map_sprite_%dk_known", (size)))
        .else
            jsr .ident(.sprintf("chr__map_%dk_known", (size)))
        .endif
    .endif
.endmacro

.macro chr_latch slot, bank
    .assert NES_MAPPER = 9 || NES_MAPPER = 10, lderror, "CHR latch selection requires MMC2 or MMC4"
    .assert (slot) >= 0 && (slot) < 4, lderror, "invalid CHR latch slot"
    .assert (bank) >= 0 && (bank) < CHR_CAPACITY_KIB / 4, lderror, "CHR bank outside configured capacity"
    lda #<(bank)
    ldx #>(bank)
    ldy #<(slot)
    jsr chr__map_4k_latch_known
.endmacro

.macro chr_mode mode
    .assert NES_MAPPER = 5, lderror, "CHR mode selection requires MMC5"
    .assert (mode) >= 0 && (mode) < 4, lderror, "invalid MMC5 CHR mode"
    lda #<(mode)
    jsr _mmc5_chr_mode
.endmacro

.macro chr_frame bank
    .assert NES_MAPPER = 30 || NES_MAPPER = 28, lderror, "frame CHR selector requires Mapper 30 or A53"
    .assert (bank) >= 0 && (bank) < CHR_CAPACITY_KIB / 8, lderror, "CHR frame bank outside configured capacity"
    lda #<(bank)
    jsr chr__frame_native
.endmacro

.endif
