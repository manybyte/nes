.include "m30.inc"
.importzp ptr4, tmp1, tmp2, tmp3, tmp4
.import m30__run
.condes _m30_flash_id, 6
.export _m30_flash_id

.segment "RODATA"
routine:
    lda bank__reg
    and #<~PRG_FIELD
    sta ptr4                  ; bank 0, other fields kept
    ora #1
    sta ptr4+1                ; bank 1, other fields kept
    lda ptr4
    tax
    sta bank__conflict,x      ; bank 0 mapped: chip addresses 0 and 1 at $8000/$8001
    lda $8000
    sta tmp1                  ; the same two bytes in normal mode
    lda $8001
    sta tmp2
    lda ptr4+1                ; bank 1 mapped: $9555 reaches chip address $5555
    tax
    sta bank__conflict,x
    lda #$AA
    sta FLASH_UNLOCK_1
    lda ptr4                  ; bank 0 mapped: $AAAA reaches chip address $2AAA
    tax
    sta bank__conflict,x
    lda #$55
    sta FLASH_UNLOCK_2
    lda ptr4+1
    tax
    sta bank__conflict,x
    lda #$90
    sta FLASH_UNLOCK_1        ; software id mode
    lda ptr4
    tax
    sta bank__conflict,x      ; bank 0 mapped: the id at chip addresses 0 and 1
    lda $8000
    sta tmp3                  ; manufacturer
    lda $8001
    sta tmp4                  ; product
    lda ptr4+1
    tax
    sta bank__conflict,x
    lda #$F0
    sta FLASH_UNLOCK_1        ; exit software id mode
    lda tmp3
    cmp tmp1
    bne chip
    lda tmp4
    cmp tmp2
    bne chip
    lda #0                    ; the unlock changed nothing: the chip is not writable
    rts
chip:
    lda tmp4
    rts
routine_end:

.segment "CODE"
_m30_flash_id:
    lda #<routine
    sta ptr4
    lda #>routine
    sta ptr4+1
    ldy #routine_end - routine
    jmp m30__run

.assert routine_end - routine <= RAM_ROUTINE_MAX, lderror, "m30 flash routine over the RAM buffer"
