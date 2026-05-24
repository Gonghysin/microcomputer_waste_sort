$include (common.inc)

        PUBLIC OPEN_PLASTIC, OPEN_GLASS, OPEN_KITCHEN, OPEN_HARM, DO_CLEAN, THROW_TRASH
        EXTRN CODE (UPDATE_FLAGS, DISPLAY_REFRESH_BUF, DISPLAY_SHOW_FULL, DISPLAY_SHOW_ERROR)
        EXTRN CODE (BUZZER_START_1S)
        EXTRN CODE (PROG_SHOW_FULL, PROG_SHOW_CLEAR)

LID_SEG SEGMENT CODE
        RSEG LID_SEG

; 处理“塑料”开盖请求：首次开盖启动 8s 倒计时，已开盖则减少剩余容量并刷新显示/指示灯。
OPEN_PLASTIC:
        MOV A, LID_STAT
        JZ OPEN_P_FIRST
        CJNE A, #01H, OPEN_P_EXIT
        MOV A, R0
        JZ PLASTIC_FULL
        DEC R0
        LCALL LID_REFRESH
        RET

OPEN_P_FIRST:
        MOV A, R0
        JZ PLASTIC_FULL
        MOV LID_STAT, #01H
        MOV TMR_SEC, #08H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_P_PIN
        LCALL PROG_SHOW_FULL
        SETB TR0
        LCALL LID_REFRESH
        RET

PLASTIC_FULL:
        MOV A, #01H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
OPEN_P_EXIT:
        RET

; 处理“玻璃”开盖请求：首次开盖启动 8s 倒计时，已开盖则减少剩余容量并刷新显示/指示灯。
OPEN_GLASS:
        MOV A, LID_STAT
        JZ OPEN_G_FIRST
        CJNE A, #02H, OPEN_G_EXIT
        MOV A, R1
        JZ GLASS_FULL
        DEC R1
        LCALL LID_REFRESH
        RET

OPEN_G_FIRST:
        MOV A, R1
        JZ GLASS_FULL
        MOV LID_STAT, #02H
        MOV TMR_SEC, #08H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_G_PIN
        LCALL PROG_SHOW_FULL
        SETB TR0
        LCALL LID_REFRESH
        RET

GLASS_FULL:
        MOV A, #02H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
OPEN_G_EXIT:
        RET

; 处理“厨余”开盖请求：首次开盖启动 8s 倒计时，已开盖则减少剩余容量并刷新显示/指示灯。
OPEN_KITCHEN:
        MOV A, LID_STAT
        JZ OPEN_K_FIRST
        CJNE A, #03H, OPEN_K_EXIT
        MOV A, R2
        JZ KITCHEN_FULL
        DEC R2
        LCALL LID_REFRESH
        RET

OPEN_K_FIRST:
        MOV A, R2
        JZ KITCHEN_FULL
        MOV LID_STAT, #03H
        MOV TMR_SEC, #08H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_K_PIN
        LCALL PROG_SHOW_FULL
        SETB TR0
        LCALL LID_REFRESH
        RET

KITCHEN_FULL:
        MOV A, #03H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
OPEN_K_EXIT:
        RET

; 处理“有害”开盖请求：首次开盖启动 8s 倒计时，已开盖则减少剩余容量并刷新显示/指示灯。
OPEN_HARM:
        MOV A, LID_STAT
        JZ OPEN_H_FIRST
        CJNE A, #04H, OPEN_H_EXIT
        MOV A, R3
        JZ HARM_FULL
        DEC R3
        LCALL LID_REFRESH
        RET

OPEN_H_FIRST:
        MOV A, R3
        JZ HARM_FULL
        MOV LID_STAT, #04H
        MOV TMR_SEC, #08H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_H_PIN
        LCALL PROG_SHOW_FULL
        SETB TR0
        LCALL LID_REFRESH
        RET

HARM_FULL:
        MOV A, #04H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
OPEN_H_EXIT:
        RET

; Input: A = EV_NUM1..EV_NUM9. Deduct that amount from the currently opened bin.
THROW_TRASH:
        MOV COUNT, A
        MOV A, LID_STAT
        JZ THROW_EXIT

        MOV A, COUNT
        CLR C
        SUBB A, #EV_NUM1
        JC THROW_EXIT
        MOV COUNT, A
        CLR C
        SUBB A, #09H
        JNC THROW_EXIT
        MOV A, COUNT
        INC A
        MOV COUNT, A

        MOV A, LID_STAT
        CJNE A, #01H, THROW_CHK_G
THROW_P_DO:
        MOV A, R0
        CLR C
        SUBB A, COUNT
        JC THROW_P_ERR
        MOV R0, A
        LCALL LID_REFRESH
        RET

THROW_P_ERR:
        MOV A, #01H
        SJMP THROW_ERROR

THROW_CHK_G:
        CJNE A, #02H, THROW_CHK_K
THROW_G_DO:
        MOV A, R1
        CLR C
        SUBB A, COUNT
        JC THROW_G_ERR
        MOV R1, A
        LCALL LID_REFRESH
        RET

THROW_G_ERR:
        MOV A, #02H
        SJMP THROW_ERROR

THROW_CHK_K:
        CJNE A, #03H, THROW_H
THROW_K_DO:
        MOV A, R2
        CLR C
        SUBB A, COUNT
        JC THROW_K_ERR
        MOV R2, A
        LCALL LID_REFRESH
        RET

THROW_K_ERR:
        MOV A, #03H
        SJMP THROW_ERROR

THROW_H:
THROW_H_DO:
        MOV A, R3
        CLR C
        SUBB A, COUNT
        JC THROW_H_ERR
        MOV R3, A
        LCALL LID_REFRESH
        RET

THROW_H_ERR:
        MOV A, #04H

THROW_ERROR:
        LCALL DISPLAY_SHOW_ERROR
        LCALL BUZZER_START_1S
        LCALL LID_FORCE_CLOSE

THROW_EXIT:
        RET

LID_FORCE_CLOSE:
        MOV A, LID_STAT
        JZ LID_CLOSE_DONE
        CJNE A, #01H, LID_CLOSE_G
        SETB LID_P_PIN
        SJMP LID_CLOSE_COMMON

LID_CLOSE_G:
        CJNE A, #02H, LID_CLOSE_K
        SETB LID_G_PIN
        SJMP LID_CLOSE_COMMON

LID_CLOSE_K:
        CJNE A, #03H, LID_CLOSE_H
        SETB LID_K_PIN
        SJMP LID_CLOSE_COMMON

LID_CLOSE_H:
        SETB LID_H_PIN

LID_CLOSE_COMMON:
        MOV LID_STAT, #00H
        MOV TMR_SEC, #00H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        LCALL PROG_SHOW_CLEAR

LID_CLOSE_DONE:
        RET

; 刷新指示灯与数码管显示缓冲区（根据当前 R0~R3/LID_STAT 等状态）。
LID_REFRESH:
        LCALL UPDATE_FLAGS
        LCALL DISPLAY_REFRESH_BUF
        RET

; 清空动作：把 4 类容量重置为 9，并清零计数后刷新显示/指示灯。
DO_CLEAN:
        MOV R0, #09H
        MOV R1, #09H
        MOV R2, #09H
        MOV R3, #09H
        LCALL LID_REFRESH
        RET

        END
