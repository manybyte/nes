.export bank__init, cnrom__chr

.segment "BSS"
cnrom__chr: .res 1

.segment "STARTUP_MAP"
bank__init:
    lda #0
    sta *-1                  ; the immediate operand drives zero on the ROM bus
    sta cnrom__chr
