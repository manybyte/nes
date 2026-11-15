.include "m30.inc"
.importzp ptr1, ptr2, ptr3, ptr4, tmp1, tmp2, tmp3, tmp4
.import m30__run, popa, popax
.condes _m30_flash_write, 6
.export _m30_flash_write

.segment "RODATA"
; tmp1 = PRG bank, ptr1 = destination, ptr2 = source, ptr3 = byte count
routine:
    lda bank__reg
    and #<~PRG_FIELD
    sta ptr4                  ; bank 0, other fields kept
    ora #1
    sta ptr4+1                ; bank 1, other fields kept
    ldy #0
    lda ptr3
    ora ptr3+1
    beq wrote
next:
    lda (ptr2),y
    sta tmp2                  ; the source byte, read before the unlock switches banks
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
    lda #$A0
    sta FLASH_UNLOCK_1        ; byte program
    lda tmp1
    and #PRG_FIELD
    ora ptr4
    tax
    sta bank__conflict,x      ; the target bank, for the data write only
    lda tmp2
    sta (ptr1),y
    lda #$FF
    sta tmp3
    sta tmp4
poll:
    lda (ptr1),y              ; a programmed byte reads back
    cmp tmp2
    beq programmed
    dec tmp3
    bne poll
    dec tmp4
    bne poll
    lda #0
    rts
programmed:
    inc ptr1
    bne :+
    inc ptr1+1
:
    inc ptr2
    bne :+
    inc ptr2+1
:
    lda ptr3
    bne :+
    dec ptr3+1
:
    dec ptr3
    lda ptr3
    ora ptr3+1
    bne next
wrote:
    lda #1
    rts
routine_end:

.segment "CODE"
_m30_flash_write:
    sta ptr3
    stx ptr3+1
    jsr popax
    sta ptr2
    stx ptr2+1
    jsr popax
    sta ptr1
    stx ptr1+1
    jsr popa
    sta tmp1
    lda #<routine
    sta ptr4
    lda #>routine
    sta ptr4+1
    ldy #routine_end - routine
    jmp m30__run

.assert routine_end - routine <= RAM_ROUTINE_MAX, lderror, "m30 flash routine over the RAM buffer"
