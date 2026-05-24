$include (common.inc)

        EXTRN CODE (Init_Device)
        EXTRN CODE (KEY_SCAN_RAW, KEY_FSM)
        EXTRN CODE (OPEN_PLASTIC, OPEN_GLASS, OPEN_KITCHEN, OPEN_HARM, DO_CLEAN, THROW_TRASH)
        EXTRN CODE (TMR0_ISR, INT0_ISR, PROG_INIT)
        EXTRN CODE (RAND10)
        EXTRN CODE (UPDATE_FLAGS)
        EXTRN CODE (DISPLAY_INIT, DISPLAY_REFRESH_BUF)
        EXTRN CODE (BUZZER_INIT)

        PUBLIC START

        ORG 0000H
        LJMP START

        ORG 0003H
        LJMP INT0_ISR

        ORG 000BH
        LJMP TMR0_ISR

; 系统复位后程序入口：初始化外设/变量并进入主循环。
START:
        LCALL Init_Device

        MOV TMOD, #01H
        MOV TH0, #0FCH
        MOV TL0, #018H

        SETB TR0
        MOV P1, #000H
        MOV P2, #0FFH
        MOV P3, #0FDH
        MOV P0, #03FH
        CLR TR0

        LCALL DISPLAY_INIT
        LCALL BUZZER_INIT
        LCALL PROG_INIT
        LCALL DISPLAY_REFRESH_BUF
        LCALL UPDATE_FLAGS

        MOV A, TL0
        ADD A, #37H
        MOV SEED, A

        CLR TR0
        SETB ET0
        SETB IT0
        SETB EX0
        SETB EA

        LCALL RAND10
        MOV R0, A
        LCALL RAND10
        MOV R1, A
        LCALL RAND10
        MOV R2, A
        LCALL RAND10
        MOV R3, A

        MOV LID_STAT, #00H
        MOV TMR_SEC, #00H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H

        MOV KEY_STATE, #IDLE
        MOV KEY_CNT, #00H
        MOV KEY_NOW, #NO_KEY
        MOV KEY_LAST, #NO_KEY
        MOV KEY_EVENT, #EV_NONE
        MOV KEY_MS, #00H
        CLR KEY_SCAN_FLAG

        SETB TR0


; 主循环：等待按键扫描标志，处理按键事件并触发对应开盖/清空动作。
MAIN:
        JNB KEY_SCAN_FLAG, MAIN
        CLR KEY_SCAN_FLAG

        LCALL KEY_SCAN_RAW
        LCALL KEY_FSM

        MOV A, KEY_EVENT
        JZ MAIN

        CJNE A, #EV_PLASTIC, MAIN_CHK_G
        MOV KEY_EVENT, #EV_NONE
        LCALL OPEN_PLASTIC
        SJMP MAIN

MAIN_CHK_G:
        CJNE A, #EV_GLASS, MAIN_CHK_K
        MOV KEY_EVENT, #EV_NONE
        LCALL OPEN_GLASS
        SJMP MAIN

MAIN_CHK_K:
        CJNE A, #EV_KITCHEN, MAIN_CHK_H
        MOV KEY_EVENT, #EV_NONE
        LCALL OPEN_KITCHEN
        SJMP MAIN

MAIN_CHK_H:
        CJNE A, #EV_HARM, MAIN_CHK_C
        MOV KEY_EVENT, #EV_NONE
        LCALL OPEN_HARM
        SJMP MAIN

MAIN_CHK_C:
        CJNE A, #EV_CLEAN, MAIN_CHK_NUM
        MOV KEY_EVENT, #EV_NONE
        LCALL DO_CLEAN
        SJMP MAIN

MAIN_CHK_NUM:
        MOV KEY_EVENT, #EV_NONE
        LCALL THROW_TRASH
        SJMP MAIN

        END
