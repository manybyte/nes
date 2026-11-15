NES_LIBRARY = 1
.include "nes/ppu.inc"
.include "nes/pal.inc"
.importzp ptr1, tmp1, ppu__ctrl_shadow, c_sp
.export pal__shadow, pal__upload, pal__dirty, pal__bright, pal__load, pal__refresh, pal__nmi_upload

.segment "BSS"
pal__shadow: .res 32
pal__upload: .res 32
pal__dirty:  .res 1

.segment "DATA"
pal__bright: .byte 4

LEVEL_PLAIN = 4
COLUMN_DARK = $0D
BLACK       = $0F
WHITE       = $30
BLACK_RAMP  = $F0
COLOR_LIMIT = $40
PAL_COLORS  = 32
PAL_HALF    = 16

.segment "RODATA"
step: .byte $40-1, $30-1, $20-1, $10-1, 0, $10, $20, $30, $40

.segment "CODE"
.proc _pal_all
    ldy #PAL_COLORS
    bne pal__from_first
.endproc

.proc _pal_bg
    ldy #PAL_HALF
.endproc

pal__from_first:
    sta ptr1
    stx ptr1+1
    sty tmp1
    ldy #0

pal__load:
    lda pal__bright
    cmp #LEVEL_PLAIN
    bne load_loop
plain_loop:
    lda (ptr1),y
    sta pal__shadow,y
    sta pal__upload,y
    iny
    cpy tmp1
    bne plain_loop
    beq mark
load_loop:
    lda (ptr1),y
    sta pal__shadow,y
    iny
    cpy tmp1
    bne load_loop

pal__refresh:
    ldy pal__bright
    lda step,y
    sta tmp1
    ldx #PAL_COLORS-1
    cpy #LEVEL_PLAIN
    beq copy_loop
    bcs bright_loop

dark_loop:
    lda pal__shadow,x
    and #$0F
    cmp #COLUMN_DARK
    bcs dark_black
    lda pal__shadow,x
    sbc tmp1
    bcs dark_store
dark_black:
    lda #BLACK
dark_store:
    sta pal__upload,x
    dex
    bpl dark_loop
    bmi mark

bright_loop:
    lda pal__shadow,x
    and #$0F
    cmp #COLUMN_DARK
    lda pal__shadow,x
    bcc bright_add
    lda #BLACK_RAMP-1
bright_add:
    adc tmp1
    cmp #COLOR_LIMIT
    bcc bright_store
    lda #WHITE
bright_store:
    sta pal__upload,x
    dex
    bpl bright_loop
    bmi mark

copy_loop:
    lda pal__shadow,x
    sta pal__upload,x
    lda pal__shadow-1,x
    sta pal__upload-1,x
    dex
    dex
    bpl copy_loop

mark:
    lda #1
    sta pal__dirty
    rts

.segment "NMI_PAL"
.proc pal__nmi_upload
    PALETTE_ADDR = $3F00

    lda pal__dirty
    bne upload
    jmp done
upload:
    lda ppu__ctrl_shadow
    and #<~PPU_CTRL_INC32
    sta PPU_CTRL
    lda #>PALETTE_ADDR          ; the latch is clear: NMI_CORE_2 reset it, the vbuf flush writes $2006 in pairs
    sta PPU_ADDR
    lda #<PALETTE_ADDR
    sta PPU_ADDR
    sta pal__dirty
.repeat 32, i
.if i >= 16 && (i .mod 4) = 0
    lda pal__upload+i-16
.else
    lda pal__upload+i
.endif
    sta PPU_DATA
.endrepeat
done:
.endproc

.segment "CODE"
.proc _pal_spr
    sec
    sbc #PAL_HALF
    sta ptr1
    txa
    sbc #0
    sta ptr1+1
    lda #PAL_COLORS
    sta tmp1
    ldy #PAL_HALF
    jmp pal__load
.endproc

.proc _pal_col
    PAL_INDEX_MASK = $1F

    pha
    ldy #0
    lda (c_sp),y
    and #PAL_INDEX_MASK
    tax
    pla
    sta pal__shadow,x
    inc c_sp
    bne popped
    inc c_sp+1
popped:
    ldy pal__bright
    cpy #LEVEL_PLAIN
    bne refresh
    sta pal__upload,x
    jmp mark
refresh:
    jmp pal__refresh
.endproc

.proc _pal_clear
    lda #BLACK
    ldx #PAL_COLORS-1
    ldy pal__bright
    cpy #LEVEL_PLAIN
    bne fill
plain:
    sta pal__shadow,x
    sta pal__upload,x
    dex
    bpl plain
    jmp mark
fill:
    sta pal__shadow,x
    dex
    bpl fill
    jmp pal__refresh
.endproc

.proc _pal_bright
    LEVEL_MAX = 8

    cmp #LEVEL_MAX+1
    bcc store
    lda #LEVEL_MAX
store:
    sta pal__bright
    jmp pal__refresh
.endproc
