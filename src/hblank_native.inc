NES_LIBRARY = 1
.include "nes/ppu.inc"
.include "nes/raster.inc"
.import raster__program
.if RASTER_MMC3
.importzp bank__reg
.import mmc3__chr, mmc3__invert
.else
.import NES_RASTER_MMC5_OFFSET, mmc5__mode, mmc5__chr
.importzp ppu__ctrl_shadow
.endif
.importzp ptr1
.export raster__backend_set, _raster_run, _raster_stop, _raster_marker

.segment "ZEROPAGE"
cursor: .res 2
.if !RASTER_MMC3
values: .res 4
.endif
.segment "BSS"
first: .res 2
armed: .res 1
ready: .res 1
line: .res 1
prior: .res 1
.if ::RASTER_MMC3
next_latch: .res 1
.endif
kind: .res 1
 .if RASTER_MMC3
values: .res 4
.endif
mask_wait: .res 1
ctrl_wait: .res 1
scroll_wait: .res 1

; Only the raster module's IRQ is permitted while it owns the mapper IRQ.
; The base IRQ_CORE_1 has saved A/X/Y; no code or saved bank is changed.
.segment "IRQ_HBLANK"
    lda ready
    beq inactive
    jmp effect
inactive:

.segment "NMI_MAP"
    lda armed
    beq disarmed
    lda first
    sta cursor
    lda first+1
    sta cursor+1
    jsr load_event
    lda #1
    sta ready
disarmed:

.segment "RASTER_TIMED"
.align $10
.proc wait
    cpy #0
    beq done
repeat:
    dey
    bne repeat
done:
    rts
.assert >repeat = >done, lderror, "raster IRQ delay crosses a page"
.endproc

.segment "CODE"
.proc load_event
    ldy #0
    lda (cursor),y
    sta line
    beq done
    iny
    lda (cursor),y
    sta kind
    ldx #0
@data:
    iny
    lda (cursor),y
    sta values,x
    inx
    cpx #4
    bne @data
    lda kind
    cmp #4
    bne @advance
    ; Save the event cursor on the stack while resolving live scroll data.
    lda cursor
    pha
    lda cursor+1
    pha
    lda values
    sta cursor
    lda values+1
    sta cursor+1
    ldy #0
@live:
    lda (cursor),y
    sta a:values,y
    iny
    cpy #4
    bne @live
    pla
    sta cursor+1
    pla
    sta cursor
    lda #2
    sta kind
@advance:
    clc
    lda cursor
    adc #6
    sta cursor
    bcc :+
    inc cursor+1
:
.if ::RASTER_MMC3
    ldy #0
    lda (cursor),y
    beq last_latch
    sec
    sbc line
    sec
    sbc #1
    bcs set_latch
last_latch:
    lda #$FF
set_latch:
    sta next_latch
.endif
done:
    rts
.endproc

; All critical writes follow fixed prologue paths. Native IRQs occur
; one line earlier on MMC3, on the target line at dot 4 on MMC5.
.proc effect
.if ::RASTER_MMC3
    sta $E000
    lda next_latch
    sta $C000
    sta $C001
    sta $E001
.endif
    lda kind
    beq mask
    cmp #1
    beq ctrl
.if ::RASTER_MMC3
    cmp #5
    beq chr
.else
    cmp #6
    beq chr
.endif
scroll:
    lda values
    sta PPU_ADDR
    lda values+1
    sta PPU_SCROLL
    lda values+2
    ldx values+3
    ldy scroll_wait
    jsr wait
    sta PPU_SCROLL
    stx PPU_ADDR
    jmp next
mask:
    lda values
    ldy mask_wait
    jsr wait
    sta PPU_MASK
    jmp next
ctrl:
    lda values
    ldy ctrl_wait
    jsr wait
    sta PPU_CTRL
    jmp next
chr:
.if ::RASTER_MMC3
    ldx values
    txa
    ora mmc3__invert
    sta $8000
    lda values+1
    sta mmc3__chr,x
    ldy scroll_wait
    jsr wait
    sta $8001
    lda bank__reg
    sta $8000
.else
    ldx values
    lda values+2
    sta $5130
    lda values+1
    ldy scroll_wait
    jsr wait
    nop
    nop
    sta $5128,x
.endif
next:
.if !::RASTER_MMC3
    lda $5204
.endif
    lda line
    sta prior
    jsr load_event
    lda line
    beq last
.if !::RASTER_MMC3
    sec
    sbc prior
    jsr _raster_next
.endif
    jmp irq__core_2
last:
    lda #0
    sta ready
    jsr _raster_next
    jmp irq__core_2
.endproc
.import irq__core_2

.proc raster__backend_set
    ; raster_set validated the descriptor and preserves ptr1.
    ldy #2
    lda (ptr1),y
    sta first
    sta cursor
    iny
    lda (ptr1),y
    sta first+1
    sta cursor+1
    iny
    lda (ptr1),y
    cmp #SYS_PAL
    beq pal
.if ::RASTER_MMC3
    lda #6
    ldx #5
    ldy #0
.else
    lda #5
    ldx #4
    ldy #0
.endif
    jmp delays
pal:
.if ::RASTER_MMC3
    lda #5
    ldx #4
    ldy #0
.else
    lda #4
    ldx #3
    ldy #0
.endif
delays:
    sta mask_wait
    stx ctrl_wait
    sty scroll_wait
.if !::RASTER_MMC3
validate:
    ldy #0
    lda (cursor),y
    beq validated
    iny
    lda (cursor),y
    cmp #6
    bne advance
    lda mmc5__mode
    cmp #3
    bne invalid
    lda mmc5__chr
    cmp #$FF
    bne invalid
    lda ppu__ctrl_shadow
    and #$20
    beq invalid
advance:
    clc
    lda cursor
    adc #6
    sta cursor
    bcc validate
    inc cursor+1
    jmp validate
validated:
    lda first
    sta cursor
    lda first+1
    sta cursor+1
.endif
    ldy #0
    lda (cursor),y
    beq invalid
.if !::RASTER_MMC3
    clc
    adc #<NES_RASTER_MMC5_OFFSET
.endif
    jsr _raster_at
    cmp #0
    beq invalid
    lda #1
    sta armed
    ldx #0
    rts
invalid:
    lda #0
    tax
    rts
.endproc
_raster_run:
    lda armed
    ldx #0
    rts
_raster_stop:
    php
    sei
    lda #0
    sta ready
    sta armed
    sta raster__program
    sta raster__program+1
    jsr _raster_off
    plp
    rts
_raster_marker:
    lda #$FF
    tax
    rts
