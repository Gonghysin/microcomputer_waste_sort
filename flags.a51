$include (common.inc)

        PUBLIC UPDATE_FLAGS

FLAGS_SEG SEGMENT CODE
        RSEG FLAGS_SEG

; The real C8051F310 EVM does not provide the 4 custom full-bin indicators
; from the earlier simulation wiring. In particular, P0.1 is the KINT key on
; hardware, so this routine must not drive P0.0~P0.3.
UPDATE_FLAGS:
        RET

        END
