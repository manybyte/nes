.ifndef NES_SYS_INC
NES_SYS_INC = 1

SYS_NTSC  = 0
SYS_PAL   = 1
SYS_DENDY = 2
SYS_ALL   = 3

; the game's region: NES_REGION = SYS_NTSC, SYS_PAL, SYS_DENDY or SYS_ALL before the first library include, or -D NES_REGION=0..3 on the command line; a build tool's region setting comes in as NES_PROJECT_REGION; NTSC when nothing picks one
.ifndef NES_LIBRARY
.ifdef NES_PROJECT_REGION
.ifndef NES_REGION
NES_REGION = NES_PROJECT_REGION
.elseif NES_REGION <> NES_PROJECT_REGION
.error "NES_REGION disagrees with the project's region setting (NES_PROJECT_REGION)"
.endif
.endif
.ifndef NES_REGION
NES_REGION = SYS_NTSC
.endif
.if NES_REGION = SYS_ALL
.forceimport _sys__region_all
.elseif NES_REGION = SYS_DENDY
.forceimport _sys__region_dendy
.elseif NES_REGION = SYS_PAL
.forceimport _sys__region_pal
.elseif NES_REGION = SYS_NTSC
.forceimport _sys__region_ntsc
.else
.error "NES_REGION must be SYS_NTSC, SYS_PAL, SYS_DENDY or SYS_ALL"
.endif
.endif

.global _sys_region

.endif
