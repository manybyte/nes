.include "m30.inc"
.importzp ptr1, ptr3, ptr4, tmp1
.import m30__run, popa
.condes _m30_flash_erase, 6
.export _m30_flash_erase

.segment "RODATA"
; tmp1 = PRG bank, ptr1 = a CPU address in the sector
routine:
    lda bank__reg
    and #<~PRG_FIELD
    sta ptr4                  ; bank 0, other fields kept
    ora #1
    sta ptr4+1                ; bank 1, other fields kept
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
    lda #$80
    sta FLASH_UNLOCK_1        ; erase
    lda ptr4+1
    tax
    sta bank__conflict,x
    lda #$AA
    sta FLASH_UNLOCK_1
    lda ptr4
    tax
    sta bank__conflict,x
    lda #$55
    sta FLASH_UNLOCK_2
    lda tmp1
    and #PRG_FIELD
    ora ptr4
    tax
    sta bank__conflict,x      ; the target bank, for the $30 only
    lda #$30
    ldy #0
    sta (ptr1),y              ; sector erase
    lda #$FF
    sta ptr3
    sta ptr3+1
poll:
    lda (ptr1),y              ; an erased byte reads $FF
    cmp #$FF
    beq erased
    dec ptr3
    bne poll
    dec ptr3+1
    bne poll
    lda #0
    rts
erased:
    lda #1
    rts
routine_end:

.segment "CODE"
_m30_flash_erase:
    sta ptr1
    stx ptr1+1
    jsr popa
    sta tmp1
    flash_target
    lda #<routine
    sta ptr4
    lda #>routine
    sta ptr4+1
    ldy #routine_end - routine
    jmp m30__run
invalid:
    lda #0
    tax
    rts

.assert routine_end - routine <= RAM_ROUTINE_MAX, lderror, "m30 flash routine over the RAM buffer"
