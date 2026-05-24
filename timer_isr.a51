$include (common.inc)

        PUBLIC TMR0_ISR, PROG_TBL, PROG_INIT, PROG_SHOW_FULL, PROG_SHOW_CLEAR
        EXTRN CODE (DISPLAY_FSM, DISPLAY_TASK_1MS, BUZZER_TASK_1MS)

TIMER_SEG SEGMENT CODE
        RSEG TIMER_SEG

; 初始化 74HCT164 进度灯输出并清零当前显示；D1~D8 为共阳极，低电平点亮。
PROG_INIT:
        CLR SR_CLK_PIN
        CLR SR_DATA_PIN
        LCALL PROG_SHOW_CLEAR
        RET

PROG_SHOW_FULL:
        MOV A, #00H
        LCALL PROG_OUT
        RET

PROG_SHOW_CLEAR:
        MOV A, #0FFH
        LCALL PROG_OUT
        RET

; T0 中断服务程序（1ms）：驱动显示/蜂鸣器节拍，产生按键扫描标志，并负责开盖倒计时与自动关盖输出。
TMR0_ISR:
        PUSH ACC
        PUSH PSW
        PUSH DPH
        PUSH DPL
        PUSH B

        CLR TR0
        MOV TH0, #0FCH
        MOV TL0, #018H
        SETB TR0

        LCALL DISPLAY_TASK_1MS
        LCALL BUZZER_TASK_1MS

        INC KEY_MS
        MOV A, KEY_MS
        CJNE A, #10, TMR0_KEY_DONE
        MOV KEY_MS, #00H
        SETB KEY_SCAN_FLAG

TMR0_KEY_DONE:
        MOV A, LID_STAT
        JZ TMR0_EXIT

        INC TMR_MS_L
        MOV A, TMR_MS_L
        JNZ TMR0_CHECK
        INC TMR_MS_H

TMR0_CHECK:
        MOV A, TMR_MS_H
        CLR C
        SUBB A, #03H
        JC TMR0_EXIT
        JNZ TMR0_SEC_PASS
        MOV A, TMR_MS_L
        CLR C
        SUBB A, #0E8H
        JC TMR0_EXIT

TMR0_SEC_PASS:
        CLR C
        MOV A, TMR_MS_L
        SUBB A, #0E8H
        MOV TMR_MS_L, A
        MOV A, TMR_MS_H
        SUBB A, #03H
        MOV TMR_MS_H, A

        DEC TMR_SEC
        MOV A, TMR_SEC
        JZ TMR0_TIME_UP
        MOV DPTR, #PROG_TBL
        MOVC A, @A+DPTR
        LCALL PROG_OUT
        SJMP TMR0_EXIT

TMR0_TIME_UP:
        LCALL PROG_SHOW_CLEAR
        MOV A, LID_STAT
        CJNE A, #01H, CHK_G
        SETB LID_P_PIN
        SJMP TMR0_CLOSE

CHK_G:
        CJNE A, #02H, CHK_K
        SETB LID_G_PIN
        SJMP TMR0_CLOSE

CHK_K:
        CJNE A, #03H, CHK_H
        SETB LID_K_PIN
        SJMP TMR0_CLOSE

CHK_H:
        SETB LID_H_PIN

TMR0_CLOSE:
        MOV LID_STAT, #00H

TMR0_EXIT:
        LCALL DISPLAY_FSM
        POP B
        POP DPL
        POP DPH
        POP PSW
        POP ACC
        RETI

PROG_OUT:
        PUSH ACC
        PUSH B
        MOV B, #08H

PROG_SHIFT:
        RLC A
        MOV SR_DATA_PIN, C
        SETB SR_CLK_PIN
        CLR SR_CLK_PIN
        DJNZ B, PROG_SHIFT

        POP B
        POP ACC
        RET

PROG_TBL:
        DB 0FFH
        DB 07FH
        DB 03FH
        DB 01FH
        DB 00FH
        DB 007H
        DB 003H
        DB 001H
        DB 000H

        END
