NES_LIBRARY = 1
.include "nes/oam.inc"
.include "nes/oam_clip_core.inc"
.importzp oam__cursor, oam__full
.forceimport oam__nmi_dma

.segment "CODE"
nes_oam_clip_core oam_meta_clip_asm, OAM_BUF, oam__cursor, oam__full, oam_clip_data, oam_clip_x, oam_clip_y, 0, 1, 0
.export oam_meta_clip_asm_ready := oam_meta_clip_asm::ready
