; Each 1 KiB page begins with a two-byte physical index.
; Pages 1 and 2 also supply solid sprite/background tiles for MMC5.
.macro chr_marker page
    .if page = 1
        .byte <(page), >(page)
        .res 6, $FF
        .res 8, 0
        .res 8, $FF
        .res 8, 0
        .res $3E0, 0
    .elseif page = 2
        .byte <(page), >(page)
        .res 6, 0
        .res 8, $FF
        .res $3F0, 0
    .else
        .byte <(page), >(page)
        .res $3FE, 0
    .endif
.endmacro
.if TEST_MAPPER = 5 || TEST_MAPPER = 4 || TEST_MAPPER = 1
    .repeat CHR_ROM, bank
        .segment .sprintf("CHR%d", bank)
        .repeat 8, page
            chr_marker bank * 8 + page
        .endrepeat
    .endrepeat
.elseif TEST_MAPPER = 9 || TEST_MAPPER = 10
    .repeat CHR_ROM * 2, bank
        .segment .sprintf("CHR%d", bank)
        .repeat 4, page
            chr_marker bank * 4 + page
        .endrepeat
    .endrepeat
.else
    .segment "CHARS"
    .repeat CHR_ROM * 8, page
        chr_marker page
    .endrepeat
.endif
