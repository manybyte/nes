NES_LIBRARY = 1
.include "nes/ppu.inc"
.include "nes/nmi.inc"
.importzp ppu__ctrl_shadow, ppu__mask_shadow, ppu__scroll_x, ppu__scroll_y
.exportzp nmi__ready, nmi__frames, nmi__tmp, nmi__sp
.exportzp _nmi_frame_count := nmi__frames
.export nmi__entry, nmi__lag, nmi__core_4

.segment "ZEROPAGE"
nmi__ready:  .res 1
nmi__frames: .res 1
nmi__tmp:    .res 3
nmi__sp:     .res 1

.segment "NMI_CORE_1"
.proc nmi__entry
    pha
    txa
    pha
    tya
    pha
.endproc

.segment "NMI_CORE_2"
.proc nmi__ready_test
    lda nmi__ready
    bne ready
    jmp nmi__lag
ready:
    bit PPU_STATUS
.endproc

.segment "NMI_CORE_3"
    lda ppu__ctrl_shadow
    sta PPU_CTRL
    lda ppu__scroll_x
    sta PPU_SCROLL
    lda ppu__scroll_y
    sta PPU_SCROLL
    lda ppu__mask_shadow
    sta PPU_MASK
nmi__lag:

.segment "NMI_CORE_4"
nmi__core_4:
    inc nmi__frames
    lda #0
    sta nmi__ready
    pla
    tay
    pla
    tax
    pla
    rti

.segment "CODE"
.proc _nmi_wait
    lda #1
    sta nmi__ready
wait:
    lda nmi__ready
    bne wait
    rts
.endproc

.proc _nmi_delay
    tax
    beq done
frame:
    jsr _nmi_wait
    dex
    bne frame
done:
    rts
.endproc

.proc _nmi_frames
    lda nmi__frames
    ldx #0
    rts
.endproc
