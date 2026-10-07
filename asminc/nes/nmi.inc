.ifndef NES_NMI_INC
NES_NMI_INC = 1

.include "nes/sys.inc"

.global _nmi_wait
.global _nmi_delay
.global _nmi_frames
.global _nmi_set_hook

.endif
