NES_LIBRARY = 1
.include "hook.inc"
.include "nes/nmi.inc"
.importzp nmi__ready
.forceimport bank__restore
.export nmi__hook, nmi__hook_call

.segment "BSS"
.align 2
nmi__hook: .res 2

.segment "NMI_GAME_C"
nmi__hook_call:
    lda nmi__ready
    beq skip
    hook__call nmi__hook
skip:

.segment "CODE"
.proc _nmi_set_hook
    ldy #0
    sty nmi__hook+1
    sta nmi__hook
    stx nmi__hook+1
    rts
.endproc
