NES_LIBRARY = 1
.include "nes/split.inc"
.include "nes/ppu.inc"
.importzp c_sp, tmp1, tmp2, tmp3, tmp4
.import incsp2, popax

SCREEN_HEIGHT = 240
NT_LOWER_HI   = $08
NT_RIGHT_HI   = $04
COARSE_Y_MASK = $F8

.macro prepare
    .local lower, upper, left
    ldy #0
    sty tmp1
    cpx #0
    bne lower
    cmp #SCREEN_HEIGHT
    bcc upper
lower:
    sec
    sbc #SCREEN_HEIGHT
    ldy #NT_LOWER_HI
    sty tmp1
upper:
    sta tmp2
    and #COARSE_Y_MASK
    asl a
    asl a
    sta tmp4
    ldy #1
    lda (c_sp),y
    lsr a
    bcc left
    lda #NT_RIGHT_HI
    ora tmp1
    sta tmp1
left:
    dey
    lda (c_sp),y
    sta tmp3
    lsr a
    lsr a
    lsr a
    ora tmp4
    sta tmp4
    jsr incsp2
.endmacro

.macro apply
    lda tmp1
    sta PPU_ADDR
    lda tmp2
    sta PPU_SCROLL
    lda tmp3
    ldx tmp4
    sta PPU_SCROLL
    stx PPU_ADDR
.endmacro

.segment "CODE"
.proc _split_scroll
    prepare
wait_clear:
    bit PPU_STATUS
    bvs wait_clear
wait_hit:
    bit PPU_STATUS
    bvc wait_hit
    apply
    rts
.endproc

; X counts the final partial page first. Y counts the remaining full
; pages of 256 status reads. Checking the budget before each BIT keeps
; the hit-to-first-write timing identical to split_scroll.
.macro consume
    .local ready
    cpx #0
    bne ready
    cpy #0
    beq timeout
    dey
ready:
    dex
.endmacro

.proc _split_scroll_timeout
    pha
    txa
    pha
    jsr popax
    prepare
    pla
    tay
    pla
    tax
wait_clear:
    consume
    bit PPU_STATUS
    bvs wait_clear
wait_hit:
    consume
    bit PPU_STATUS
    bvc wait_hit
    apply
    lda #1
    ldx #0
    rts
timeout:
    lda #0
    tax
    rts
.endproc
