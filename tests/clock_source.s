; Let the fixture fast-forward between real NMIs to exercise wrap and
; long stalls without spending hundreds of frames in each emulator run.
.include "nes/clock.inc"
.include "nes/nmi.inc"
.importzp nmi__frames
.exportzp _test_frames := nmi__frames
.assert _nmi_frame_count = nmi__frames, lderror, "public frame counter must alias the NMI byte"
.export _test_fps
.assert .sizeof(game_clock) = 3, error, "unexpected clock size"

.segment "CODE"
.proc _test_fps
    clock_fps
    ldx #0
    rts
.endproc
