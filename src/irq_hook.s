NES_LIBRARY = 1
.include "hook.inc"
.include "nes/irq.inc"
.forceimport bank__restore
.export irq__hook, irq__hook_call

.segment "BSS"
.align 2
irq__hook: .res 2

.segment "IRQ_GAME_C"
irq__hook_call:
    hook__call irq__hook

.segment "CODE"
.proc _irq_set_hook
    ldy #0
    sty irq__hook+1
    sta irq__hook
    stx irq__hook+1
    rts
.endproc
