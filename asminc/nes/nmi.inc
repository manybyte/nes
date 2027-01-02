.ifndef NES_NMI_INC
NES_NMI_INC = 1

.include "nes/sys.inc"

.global _nmi_wait
.global _nmi_delay
.global _nmi_frames
; Read-only VBlank counter, including lag frames. Wraps at 256.
.globalzp _nmi_frame_count
.global _nmi_set_hook

; From NMI_RESERVE, defer this ready frame's VBUF and PAL stages together.
; No flag to clear. Resume ahead of every NMI_LIB contributor in link order.
.macro nmi_defer_uploads
    .local resume
    jmp resume
    .pushseg
    .segment "NMI_RESUME"
resume:
    .popseg
.endmacro

.endif
