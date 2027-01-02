.ifndef NES_NMI_JOBS_INC
NES_NMI_JOBS_INC = 1
.include "nes/sys.inc"

NMI_JOB_CAPACITY = 4
NMI_JOB_HANDLER_MAX_CYCLES = 256

.global nmi_job_try_enqueue, _nmi_job_try_enqueue, _nmi_job_pending

; A host registers a small static set of assembly handlers in fixed code.
; IDs are the table indices, in declaration order. Handler contract:
; A/Y = payload low/high; A, X, Y, flags volatile; balanced stack; RTS.
; Every path (including nested calls, through RTS) fits declared cycles.
; No C scratch/stack, PRG switching, or NMI enable changes.
.macro nmi_jobs_begin
    .pushseg
    .segment "RODATA"
    .export nmi_jobs__table, nmi_jobs__count: absolute
    nmi_jobs__table:
.endmacro

.macro nmi_job handler, cycles
    .local @eight_k, @bank_count, @fixed_start, @fixed_bank
    .import NES_MAPPER, NES_PRG_BANKS
    @eight_k = NES_MAPPER = 4 || NES_MAPPER = 5 || NES_MAPPER = 9
    @bank_count = NES_PRG_BANKS * (1 + @eight_k) / (1 + (NES_MAPPER = 7))
    @fixed_start = $C000 - $2000 * (NES_MAPPER = 9)
    @fixed_bank = @bank_count - 1 - (NES_MAPPER = 4 || NES_MAPPER = 5) - 2 * (NES_MAPPER = 9)
    .assert cycles >= 6 && cycles <= NMI_JOB_HANDLER_MAX_CYCLES, error, "NMI job: invalid declared cycle bound"
    .assert handler >= $8000 && handler <= $FFFF, lderror, "NMI job: handler must be in PRG ROM"
    .assert NES_MAPPER = 0 || NES_MAPPER = 3 || (NES_MAPPER = 7 && .bank(handler) = 0) || (NES_MAPPER <> 7 && handler >= @fixed_start && .bank(handler) >= @fixed_bank && .bank(handler) <= @fixed_bank + @eight_k * ((handler - @fixed_start) / $2000)), lderror, "NMI job: handler must be in NMI-visible fixed PRG"
    .word handler - 1
.endmacro

.macro nmi_jobs_end
    nmi_jobs__count = (* - nmi_jobs__table) / 2
    .assert nmi_jobs__count >= 1 && nmi_jobs__count <= 128, error, "NMI job: table must have 1..128 handlers"
    .popseg
.endmacro
.endif
