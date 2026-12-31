.ifndef NES_CLOCK_INC
NES_CLOCK_INC = 1

.include "nes/sys.inc"

.struct game_clock
    period    .byte
    remaining .byte
    last      .byte
.endstruct

; _clock_start: pointer on C stack, period in A (0 means 1).
; Other calls: pointer in A/X. Poll and pause return ticks in A.
; Sample at least every 255 NMIs while running. Reset restarts.
.global _clock_start, _clock_reset, _clock_poll, _clock_pause, _clock_resume

; Nominal frames per second in A, clobbers X under SYS_ALL.
.macro clock_fps
    .if ::NES_REGION = ::SYS_ALL
        .local done
        jsr _sys_region
        cmp #::SYS_PAL
        lda #60
        bcc done
        lda #50
done:
    .elseif ::NES_REGION = ::SYS_NTSC
        lda #60
    .else
        lda #50
    .endif
.endmacro

.endif
