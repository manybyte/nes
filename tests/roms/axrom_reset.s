.include "nes/bank.inc"
.forceimport __STARTUP__
.import _test_pass, _test_fail
.import bank__conflict
.export _main

PPU_CTRL   = $2000
PPU_STATUS = $2002
PPU_ADDR   = $2006
PPU_DATA   = $2007

; The restart count and the mismatch flag live in CHR-RAM at $1000/$1001:
; start-up clears CPU RAM $0000-$07FF but never writes the PPU itself, so
; both survive the jmp ($FFFC) restarts below. $0000 was not free: the
; harness's font.s uploads its font there from STARTUP_GAME on every boot,
; so the bytes sit past the font.
COUNT = $00
FLAG  = $01
BASE  = $10

; Marker byte = bank number, at $8000 in every bank.
.repeat 8, bank
.segment .sprintf("PRG%d", bank)
    .byte bank
.endrepeat

.segment "BSS"
count_tmp: .res 1

.segment "DATA"
; Runs from the RAM copy: mapping bank k switches the whole 32 KB window,
; PRG0's code included.
ram_reset:
    tax
    sta a:bank__conflict,x    ; map bank k through the bus-conflict table
    lda $8000                 ; the mapped bank's marker
    sta count_tmp
    txa
    cmp count_tmp
    beq matched
    bit PPU_STATUS            ; mismatch: set the flag beside the count
    lda #BASE
    sta PPU_ADDR
    lda #FLAG
    sta PPU_ADDR
    lda #1
    sta PPU_DATA
matched:
    lda #0
    sta PPU_CTRL              ; NMIs off, as at a real reset: nothing maps bank 0 for the stub
    jmp ($FFFC)

.segment "CODE"
_main:
    jsr read_chr              ; A = restart count k
    cmp #8
    beq done
    sta count_tmp
    clc
    adc #1
    bit PPU_STATUS            ; store k+1
    ldx #BASE
    stx PPU_ADDR
    ldx #COUNT
    stx PPU_ADDR
    sta PPU_DATA
    lda count_tmp
    jmp ram_reset
done:
    lda #FLAG
    jsr read_chr_at
    beq :+
    lda #1
    jmp _test_fail
:
    jmp _test_pass

read_chr:                       ; CHR-RAM $1000 -> A
    lda #COUNT
read_chr_at:                    ; CHR-RAM $1000+A -> A; the first read feeds the buffer
    pha
    bit PPU_STATUS
    lda #BASE
    sta PPU_ADDR
    pla
    sta PPU_ADDR
    lda PPU_DATA
    lda PPU_DATA
    rts
