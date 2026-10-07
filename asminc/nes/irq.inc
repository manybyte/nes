.ifndef NES_IRQ_INC
NES_IRQ_INC = 1

.include "nes/sys.inc"

.global _irq_on
.global _irq_off
.global _irq_set_hook

.endif
