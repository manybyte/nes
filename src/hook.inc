.importzp sreg

HOOK__SAVED = 24

.macro hook__call vector
    .local save, restore, call, done
    lda vector+1
    beq done
    ldx #0
save:
    lda sreg,x
    pha
    inx
    cpx #HOOK__SAVED
    bne save
    jsr call
    ldx #HOOK__SAVED - 1
restore:
    pla
    sta sreg,x
    dex
    bpl restore
    jmp done
call:
    jmp (vector)
done:
.endmacro
