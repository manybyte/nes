.include "nes/nmi_jobs.inc"
.include "nes/nmi.inc"
.import pal__dirty
.export _job_executed, _job_low, _job_high, _job_ids, _reserve_jobs
.export _queue_pal_dirty := pal__dirty

.segment "BSS"
_job_executed: .res 1
_job_low: .res 5
_job_high: .res 5
_job_ids: .res 5
_reserve_jobs: .res 1

.segment "CODE"
.proc Handler0
    ldx _job_executed
    sta _job_low,x
    tya
    sta _job_high,x
    lda #0
    sta _job_ids,x
    inc _job_executed
    rts
.endproc
.proc Handler1
    ldx _job_executed
    sta _job_low,x
    tya
    sta _job_high,x
    lda #1
    sta _job_ids,x
    inc _job_executed
    rts
.endproc

nmi_jobs_begin
    nmi_job Handler0, 40
    nmi_job Handler1, 40
nmi_jobs_end

.segment "NMI_RESERVE"
    lda _reserve_jobs
    beq :+
    nmi_defer_uploads
:
