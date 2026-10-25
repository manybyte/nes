.include "nes/ppu.inc"
.include "nes/nmi.inc"
.include "nes/irq.inc"
.include "nes/mapper_mmc3.inc"
.forceimport __STARTUP__
.importzp nmi__frames
.import _test_pass, _test_fail
.export _main

FIRST   = 80
SECOND  = 120
FRAMES  = 16
OAM_ADDR = $2003
OAM_DMA  = $4014
OAM_PAGE = $0200
SOLID_TILE = 1
SPRITE_X   = 200

.segment "BSS"
split: .res 1
irqs:  .res 2
hits:  .res 2
phase: .res 1

.segment "IRQ_GAME"
    lda PPU_STATUS
    ldx split
    and #$40
    beq no_hit
    inc hits,x
no_hit:
    inc irqs,x
    lda next_lines,x
    jsr _mmc3_irq_next
    lda split
    eor #1
    sta split

.segment "RODATA"
next_lines:
    .byte SECOND - FIRST, 0
sprite_y:
    .byte FIRST - 2, FIRST - 1, SECOND - 2, SECOND - 1
expect_first:
    .byte FRAMES, 0, 0, 0
expect_second:
    .byte FRAMES, FRAMES, FRAMES, 0

.segment "CODE"
_main:
    lda #0
    sta PPU_CTRL
    sta PPU_MASK
    jsr patterns
    jsr nametable
    lda #FIRST
    jsr _mmc3_irq_at
    lda #(PPU_CTRL_NMI | PPU_CTRL_SPR_1000)
    jsr _ppu_set_ctrl
    lda #(PPU_MASK_BG | PPU_MASK_SPR | PPU_MASK_BG_LEFT | PPU_MASK_SPR_LEFT)
    jsr _ppu_set_mask
    lda #(PPU_CTRL_NMI | PPU_CTRL_SPR_1000)
    sta PPU_CTRL
    jsr _irq_on
    lda #0
    sta phase
run_phase:
    ldx phase
    lda sprite_y,x
    sta OAM_PAGE
    lda #0
    sta OAM_PAGE+1
    sta OAM_PAGE+2
    lda #SPRITE_X
    sta OAM_PAGE+3
    jsr _nmi_wait
    lda #0
    sta OAM_ADDR
    lda #>OAM_PAGE
    sta OAM_DMA
    lda #0
    sta split
    sta irqs
    sta irqs+1
    sta hits
    sta hits+1
    ldy #FRAMES / 2
frame_pair:
    jsr _nmi_wait
    lda nmi__frames
lag:
    cmp nmi__frames
    beq lag
    dey
    bne frame_pair
    ldx phase
    lda irqs
    cmp #FRAMES
    bne lost_irq
    lda irqs+1
    cmp #FRAMES
    bne lost_irq
    lda hits
    cmp expect_first,x
    bne wrong_first
    lda hits+1
    cmp expect_second,x
    bne wrong_second
    inc phase
    lda phase
    cmp #4
    bne run_phase
    jsr _irq_off
    jsr _mmc3_irq_off
    jmp _test_pass

lost_irq:
    lda #1
    jmp fail
wrong_first:
    txa
    ora #$10
    jmp fail
wrong_second:
    txa
    ora #$20
fail:
    pha
    jsr _irq_off
    jsr _mmc3_irq_off
    pla
    jmp _test_fail

patterns:
    bit PPU_STATUS
    lda #$00
    sta PPU_ADDR
    lda #SOLID_TILE * 16
    sta PPU_ADDR
    lda #$FF
    ldx #8
solid:
    sta PPU_DATA
    dex
    bne solid
    lda #$10
    sta PPU_ADDR
    lda #$00
    sta PPU_ADDR
    lda #$FF
    sta PPU_DATA
    lda #0
    ldx #15
top_row:
    sta PPU_DATA
    dex
    bne top_row
    rts

nametable:
    bit PPU_STATUS
    lda #$20
    sta PPU_ADDR
    lda #$00
    sta PPU_ADDR
    lda #SOLID_TILE
    ldx #0
    ldy #4
fill:
    sta PPU_DATA
    inx
    bne fill
    dey
    bne fill
    rts
