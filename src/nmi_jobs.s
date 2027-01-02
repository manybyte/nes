NES_LIBRARY = 1
.include "nes/nmi_jobs.inc"
.include "nes/nmi.inc"
.include "nes/ppu.inc"
.import nmi_jobs__table, nmi_jobs__count: absolute
.export nmi_job_try_enqueue, _nmi_job_pending
.export nmi_jobs__dispatch_begin, nmi_jobs__dispatch_end

.segment "ZEROPAGE"
head:  .res 1
count: .res 1
yield: .res 1

.segment "BSS"
ids:  .res NMI_JOB_CAPACITY
args_lo: .res NMI_JOB_CAPACITY
args_hi: .res NMI_JOB_CAPACITY

.segment "CODE"
; A/X = copied argument (low/high), Y = handler ID. Mainline only.
.proc nmi_job_try_enqueue
    cpy #<nmi_jobs__count
    bcs fail
    pha
    txa
    pha
    lda count
    cmp #NMI_JOB_CAPACITY
    bcs full
    clc
    adc head
    and #(NMI_JOB_CAPACITY-1)
    tax
    tya
    sta ids,x
    pla
    sta args_hi,x
    pla
    sta args_lo,x
    inc count               ; publish only after all three bytes are copied
    ldx #0
    lda #1
    rts
full:
    pla
    pla
fail:
    lda #0
    tax
    rts
.endproc

.proc _nmi_job_pending
    ldx #0
    lda count
    rts
.endproc

.proc run
    ; RTS tail dispatch to the registered NMI-visible handler. Its RTS
    ; returns to the NMI_JOB stage. A/Y = copied argument (low/high).
    ldx head
    lda ids,x
    asl a
    tay
    lda nmi_jobs__table+1,y
    pha
    lda nmi_jobs__table,y
    pha
    lda args_hi,x
    tay
    lda args_lo,x
    rts
.endproc

; This segment lies after *all* reservation predicates and before VBUF.
; A reserved/lag frame never touches any part of this queue.
.segment "NMI_JOB"
nmi_jobs__dispatch_begin:
    lda yield
    beq try
    lda #0
    sta yield
    beq done
try:
    lda count
    beq done
    jsr run
    lda head
    clc
    adc #1
    and #(NMI_JOB_CAPACITY-1)
    sta head
    dec count               ; consume exactly once, after handler returns
    lda #1
    sta yield               ; next eligible frame is for VBUF and palette
    bit PPU_STATUS          ; reset the PPU write latch after custom work
    nmi_defer_uploads
nmi_jobs__dispatch_end:
done:
