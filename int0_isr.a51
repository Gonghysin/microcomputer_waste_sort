$include (common.inc)

        PUBLIC INT0_ISR
        EXTRN CODE (SAFE_CLOSE)

INT0_SEG SEGMENT CODE
        RSEG INT0_SEG

INT0_ISR:
        PUSH ACC
        PUSH PSW

        MOV A, LID_STAT
        JZ INT0_EXIT
        LCALL SAFE_CLOSE

INT0_EXIT:
        POP PSW
        POP ACC
        RETI

        END
