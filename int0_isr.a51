$include (common.inc)

        PUBLIC INT0_ISR
        EXTRN CODE (PROG_SHOW_CLEAR)

INT0_SEG SEGMENT CODE
        RSEG INT0_SEG

; INT0 外部中断服务程序：在开盖过程中触发时强制关盖并复位开盖状态。
INT0_ISR:
        PUSH ACC
        PUSH PSW

        MOV A, LID_STAT
        JZ INT0_EXIT

        CJNE A, #01H, INT0_CHK_G
        SETB LID_P_PIN
        SJMP INT0_CLOSE

INT0_CHK_G:
        CJNE A, #02H, INT0_CHK_K
        SETB LID_G_PIN
        SJMP INT0_CLOSE

INT0_CHK_K:
        CJNE A, #03H, INT0_CHK_H
        SETB LID_K_PIN
        SJMP INT0_CLOSE

INT0_CHK_H:
        SETB LID_H_PIN

INT0_CLOSE:
        MOV LID_STAT, #00H
        MOV TMR_SEC, #00H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        LCALL PROG_SHOW_CLEAR

INT0_EXIT:
        POP PSW
        POP ACC
        RETI

        END
