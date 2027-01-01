; sim65 kernel harness. The generated records contain frame data and
; exact expected OAM output. No NES startup/NMI executes in this benchmark.
.setcpu "6502"
.export oam__nmi_dma, bench_begin, bench_end, harness_end, _parts
.exportzp oam__cursor, oam__full
.if MODE < 2
.importzp oam_clip_data, oam_clip_x, oam_clip_y
.if MODE = 0
.import oam_meta_clip_asm
.else
.import oam_meta_clip_bounds_asm
.importzp oam_clip_limits
.endif
.else
.importzp c_sp
.import _draw
.endif

.segment "ZEROPAGE"
oam__cursor: .res 1
oam__full: .res 1
.if MODE < 2
c_sp: .res 2
.endif

.segment "CODE"
; The real archive expects the OAM DMA hook. This harness isolates the
; same rendering object with stub cursor/full state and no NMI.
oam__nmi_dma:
    ldx #$FF
    txs
    lda #0
    sta c_sp
    lda #7
    sta c_sp+1
    lda #START_CURSOR
    sta oam__cursor
    lda #START_FULL
    sta oam__full
    lda #$FF
    ldx #0
:
    sta $0200,x
    inx
    bne :-
    ldx #$E0
    lda #$A5
:
    sta $0100,x
    inx
    bne :-
.if MODE < 2
    lda #<_parts
    sta oam_clip_data
    lda #>_parts
    sta oam_clip_data+1
    lda #<ORIGIN_X
    sta oam_clip_x
    lda #>ORIGIN_X
    sta oam_clip_x+1
    lda #<ORIGIN_Y
    sta oam_clip_y
    lda #>ORIGIN_Y
    sta oam_clip_y+1
.if MODE = 1
    lda #0
    sta oam_clip_limits
    sta oam_clip_limits+2
    lda #255
    sta oam_clip_limits+1
    lda #238
    sta oam_clip_limits+3
.endif
.endif

bench_begin:
.if MODE = 0
    jsr oam_meta_clip_asm
.elseif MODE = 1
    jsr oam_meta_clip_bounds_asm
.else
    jsr _draw
.endif
bench_end:
    lda oam__cursor
    cmp #END_CURSOR
    bne bad
    lda oam__full
    cmp #END_FULL
    bne bad
    tsx
    cpx #$FF
    bne bad
    lda c_sp
    bne bad
    lda c_sp+1
    cmp #7
    bne bad
    ldx #0
:
    lda $0200,x
    cmp Expected,x
    bne bad
    inx
    bne :-
    ldx #$E0
:
    lda $0100,x
    cmp #$A5
    bne :+
    inx
    bne :-
:
    txa
    eor #$FF
    clc
    adc #1
    sta $6000
    ; Return one stack-depth byte to the host via sim65 write hook.
    lda #$D0
    sta c_sp
    lda #$60
    sta c_sp+1
    lda #0
    sta $60D0
    lda #$60
    sta $60D1
    lda #1
    sta $60D2
    lda #0
    sta $60D3
    tax
    lda #1
    jsr $FFF7
    lda #0
    jmp $FFF9
bad:
    lda #1
    jmp $FFF9
harness_end:

.segment "RODATA"
_parts:
.incbin "parts.bin"
Expected:
.incbin "expected.bin"

.segment "HEADER"
.byte "sim65",2,0,<c_sp
.word $8000,$8000
