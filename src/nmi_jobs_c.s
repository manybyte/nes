NES_LIBRARY = 1
.include "nes/nmi_jobs.inc"
.importzp c_sp
.import incsp1
.export _nmi_job_try_enqueue

.segment "CODE"
; cc65 fastcall: argument A/X, one ID byte on the software stack.
.proc _nmi_job_try_enqueue
    pha
    txa
    pha
    ldy #0
    lda (c_sp),y
    tay
    pla
    tax
    pla
    jsr nmi_job_try_enqueue
    jmp incsp1
.endproc
