$include (common.inc)

        PUBLIC UPDATE_FLAGS

FLAGS_SEG SEGMENT CODE
        RSEG FLAGS_SEG

; The real C8051F310 EVM does not provide four custom full-bin indicators.
; Full-bin feedback is shown on the display as F, so do not drive P0.0~P0.3.
UPDATE_FLAGS:
        RET

        END
