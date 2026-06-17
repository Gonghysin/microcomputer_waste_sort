$include (common.inc)

        EXTRN CODE (Init_Device)
        EXTRN CODE (KEY_SCAN_RAW, KEY_FSM)
        EXTRN CODE (OPEN_PLASTIC, OPEN_GLASS, OPEN_KITCHEN, OPEN_HARM, DO_CLEAN, THROW_TRASH, SAFE_CLOSE)
        EXTRN CODE (TMR0_ISR, INT0_ISR, PROG_INIT, PROG_SHOW_FULL, PROG_SHOW_CLEAR, PROG_OUT)
        EXTRN CODE (RAND10)
        EXTRN CODE (UPDATE_FLAGS)
        EXTRN CODE (DISPLAY_INIT, DISPLAY_REFRESH_BUF)
        EXTRN CODE (BUZZER_INIT, BUZZER_START_200MS)

        PUBLIC START

        ORG 0000H
        LJMP START

        ORG 0003H
        LJMP INT0_ISR

        ORG 000BH
        LJMP TMR0_ISR

START:
        LCALL Init_Device
        CLR BUZZER_PIN

        MOV TMOD, #01H
        MOV TH0, #0FCH
        MOV TL0, #018H

        SETB TR0
        MOV P1, #000H
        MOV P2, #0FFH
        MOV P3, #0FDH
        MOV P0, #03FH
        CLR TR0

        MOV A, TL0
        ADD A, #37H
        MOV SEED, A

        SETB ET0
        SETB IT0
        SETB EX0
        SETB EA

        MOV LID_STAT, #00H
        MOV TMR_SEC, #00H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        MOV SYS_MODE, #MODE_NORMAL
        MOV MAINT_VIEW, #MAINT_VIEW_CFG
        MOV LID_OPEN_SEC_CFG, #08H

        MOV KEY_STATE, #IDLE
        MOV KEY_CNT, #00H
        MOV KEY_NOW, #NO_KEY
        MOV KEY_LAST, #NO_KEY
        MOV KEY_EVENT, #EV_NONE
        MOV KEY_MS, #00H
        MOV KEY_HOLD, #00H
        CLR KEY_SCAN_FLAG
        CLR KEY_LONG_FLAG

        MOV STAT_P_L, #00H
        MOV STAT_P_H, #00H
        MOV STAT_G_L, #00H
        MOV STAT_G_H, #00H
        MOV STAT_K_L, #00H
        MOV STAT_K_H, #00H
        MOV STAT_H_L, #00H
        MOV STAT_H_H, #00H

        LCALL DISPLAY_INIT
        LCALL BUZZER_INIT
        LCALL PROG_INIT
        LCALL DISPLAY_REFRESH_BUF
        LCALL UPDATE_FLAGS
        SETB TR0

MAIN:
        LCALL POWER_ON_SELF_TEST

        LCALL RAND10
        MOV R0, A
        LCALL RAND10
        MOV R1, A
        LCALL RAND10
        MOV R2, A
        LCALL RAND10
        MOV R3, A
        LCALL DISPLAY_REFRESH_BUF
        LCALL UPDATE_FLAGS

MAIN_LOOP: ; 主流程循环
        JNB KEY_SCAN_FLAG, MAIN_LOOP
        CLR KEY_SCAN_FLAG

        LCALL KEY_SCAN_RAW
        LCALL KEY_FSM

        MOV A, KEY_EVENT
        JZ MAIN_LOOP

        MOV A, SYS_MODE ; 当前工作模式判断
        JZ MAIN_NORMAL ; 正常模式事件处理
        LCALL HANDLE_MAINT_EVENT ; 维护模式事件处理
        SJMP MAIN_LOOP

MAIN_NORMAL: ; 正常模式事件处理
        MOV A, KEY_EVENT
        CLR C
        SUBB A, #EV_PLASTIC
        JC MAIN_NORMAL_NUM ; 数字事件分发
        MOV B, A
        CLR C
        SUBB A, #06H ; 6个正常模式事件。 -6 是为了判断是否在事件范围内，同时转换跳转索引
        JNC MAIN_NORMAL_NUM ; 数字事件分发
        MOV A, B
        LCALL MAIN_NORMAL_DISPATCH ; 正常模式事件分发
        SJMP MAIN_LOOP

MAIN_NORMAL_NUM: ; 数字事件处理
        MOV A, KEY_EVENT
        MOV KEY_EVENT, #EV_NONE
        LCALL THROW_TRASH
        SJMP MAIN_LOOP

HANDLE_MAINT_EVENT:
        MOV A, KEY_EVENT
        MOV KEY_EVENT, #EV_NONE
        CJNE A, #EV_MAINT, MAINT_NUM_DISPATCH
        LCALL TOGGLE_MAINT_MODE  ;如果事件是 EV_MAINT，就调用 TOGGLE_MAINT_MODE回到正常模式。
        RET

MAINT_NUM_DISPATCH: 
        CLR C
        SUBB A, #EV_NUM1 
        JC MAINT_DONE ; 不是维护模式里允许的数字功能键，直接结束。
        MOV B, A
        CLR C
        SUBB A, #08H
        JNC MAINT_DONE ; 不是维护模式里允许的数字功能键，直接结束。
        MOV A, B
        LCALL MAINT_EVENT_DISPATCH ; 果通过了上下界检查，就说明当前事件是合法的维护模式数字键。

MAINT_DONE:
        RET

TOGGLE_MAINT_MODE:
        MOV A, SYS_MODE
        JZ ENTER_MAINT_MODE ; SYS_MODE = 0，表示当前是正常模式，进入维护模式
        ; 否则，当前是维护模式，返回正常模式。 
        LCALL SAFE_CLOSE  ; 统一安全关垃圾桶盖
        MOV SYS_MODE, #MODE_NORMAL
        LCALL DISPLAY_REFRESH_BUF
        LCALL UPDATE_FLAGS
        RET

ENTER_MAINT_MODE:
        LCALL SAFE_CLOSE
        MOV SYS_MODE, #MODE_MAINT
        MOV MAINT_VIEW, #MAINT_VIEW_CFG
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_REFRESH_DISPLAY:
        MOV A, MAINT_VIEW
        MOV B, A
        CLR C
        SUBB A, #05H
        JNC MAINT_SHOW_DONE
        MOV A, B
        LCALL MAINT_VIEW_DISPATCH
MAINT_SHOW_DONE:
        LCALL DISPLAY_SHOW_CALC_DEC
        RET

MAIN_NORMAL_DISPATCH: ; 事件分发 散转表
        MOV KEY_EVENT, #EV_NONE
        MOV B, #03H
        MUL AB
        MOV DPTR, #MAIN_NORMAL_JT
        JMP @A+DPTR

; --- 正常模式事件跳转表 ---
MAIN_NORMAL_JT:
        LJMP MAIN_EVT_PLASTIC
        LJMP MAIN_EVT_GLASS
        LJMP MAIN_EVT_KITCHEN
        LJMP MAIN_EVT_HARM
        LJMP MAIN_EVT_CLEAN
        LJMP MAIN_EVT_MAINT

MAIN_EVT_PLASTIC:
        LCALL OPEN_PLASTIC
        RET

MAIN_EVT_GLASS:
        LCALL OPEN_GLASS
        RET

MAIN_EVT_KITCHEN:
        LCALL OPEN_KITCHEN
        RET

MAIN_EVT_HARM:
        LCALL OPEN_HARM
        RET

MAIN_EVT_CLEAN:
        LCALL DO_CLEAN
        RET

MAIN_EVT_MAINT:
        LCALL TOGGLE_MAINT_MODE
        RET


; --- 维护模式事件分发 散转表 ---

MAINT_EVENT_DISPATCH: ; 维护模式下，数字键 1~8 对应的功能分发。
        MOV B, #03H
        MUL AB
        MOV DPTR, #MAINT_EVENT_JT
        JMP @A+DPTR

MAINT_EVENT_JT:
        LJMP MAINT_EVT_NUM1
        LJMP MAINT_EVT_NUM2
        LJMP MAINT_EVT_NUM3
        LJMP MAINT_EVT_NUM4
        LJMP MAINT_EVT_NUM5
        LJMP MAINT_EVT_NUM6
        LJMP MAINT_EVT_NUM7
        LJMP MAINT_EVT_NUM8

MAINT_EVT_NUM1:
        MOV LID_OPEN_SEC_CFG, #05H
        MOV MAINT_VIEW, #MAINT_VIEW_CFG
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_EVT_NUM2:
        MOV LID_OPEN_SEC_CFG, #08H
        MOV MAINT_VIEW, #MAINT_VIEW_CFG
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_EVT_NUM3:
        MOV LID_OPEN_SEC_CFG, #0AH
        MOV MAINT_VIEW, #MAINT_VIEW_CFG
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_EVT_NUM4:
        MOV MAINT_VIEW, #MAINT_VIEW_P
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_EVT_NUM5:
        MOV MAINT_VIEW, #MAINT_VIEW_G
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_EVT_NUM6:
        MOV MAINT_VIEW, #MAINT_VIEW_K
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_EVT_NUM7:
        MOV MAINT_VIEW, #MAINT_VIEW_H
        LCALL MAINT_REFRESH_DISPLAY
        RET

MAINT_EVT_NUM8:
        LCALL CLEAR_STATS
        LCALL MAINT_REFRESH_DISPLAY
        RET

; 判断当前应该处理什么内容
; 维护模式当前页面该显示什么

MAINT_VIEW_DISPATCH:
        MOV B, #03H
        MUL AB
        MOV DPTR, #MAINT_VIEW_JT
        JMP @A+DPTR

MAINT_VIEW_JT:
        LJMP MAINT_VIEW_CFG_HANDLER
        LJMP MAINT_VIEW_P_HANDLER
        LJMP MAINT_VIEW_G_HANDLER
        LJMP MAINT_VIEW_K_HANDLER
        LJMP MAINT_VIEW_H_HANDLER

; 各处理函数只是把“当前要显示的数”放进 CALC_H:CALC_L

MAINT_VIEW_CFG_HANDLER:
        MOV CALC_H, #00H
        MOV A, LID_OPEN_SEC_CFG
        MOV CALC_L, A
        RET

MAINT_VIEW_P_HANDLER:
        MOV CALC_L, STAT_P_L
        MOV CALC_H, STAT_P_H
        RET

MAINT_VIEW_G_HANDLER:
        MOV CALC_L, STAT_G_L
        MOV CALC_H, STAT_G_H
        RET

MAINT_VIEW_K_HANDLER:
        MOV CALC_L, STAT_K_L
        MOV CALC_H, STAT_K_H
        RET

MAINT_VIEW_H_HANDLER:
        MOV CALC_L, STAT_H_L
        MOV CALC_H, STAT_H_H
        RET

; 维护模式下显示 CALC_H:CALC_L 的十进制数到数码管上。每个数码管显示一位。
; 十六进制转十进制
DISPLAY_SHOW_CALC_DEC:
        MOV DISP_BUF0, #00H
        MOV DISP_BUF1, #00H
        MOV DISP_BUF2, #00H
        MOV DISP_BUF3, #00H

; 原理： 1000 = 03E8H
; 运用循环的原因：  8051 汇编里没有方便的 16 位除法，所以这里用了最稳妥的“连续减法”
SHOW_1000_LOOP:
        MOV A, CALC_H
        CLR C
        SUBB A, #03H
        JC SHOW_100_LOOP
        JNZ TAKE_1000
        MOV A, CALC_L
        CLR C
        SUBB A, #0E8H
        JC SHOW_100_LOOP

TAKE_1000:
        MOV A, CALC_L
        CLR C
        SUBB A, #0E8H
        MOV CALC_L, A
        MOV A, CALC_H
        SUBB A, #03H
        MOV CALC_H, A
        INC DISP_BUF0
        SJMP SHOW_1000_LOOP

;  100 = 64H
SHOW_100_LOOP:
        MOV A, CALC_H
        JNZ TAKE_100
        MOV A, CALC_L
        CLR C
        SUBB A, #064H
        JC SHOW_10_LOOP

TAKE_100:
        MOV A, CALC_L
        CLR C
        SUBB A, #064H
        MOV CALC_L, A
        MOV A, CALC_H
        SUBB A, #00H
        MOV CALC_H, A
        INC DISP_BUF1
        SJMP SHOW_100_LOOP

; 10 = 0AH
SHOW_10_LOOP:
        MOV A, CALC_H
        JNZ TAKE_10
        MOV A, CALC_L
        CLR C
        SUBB A, #0AH
        JC SHOW_ONES

TAKE_10:
        MOV A, CALC_L
        CLR C
        SUBB A, #0AH
        MOV CALC_L, A
        MOV A, CALC_H
        SUBB A, #00H
        MOV CALC_H, A
        INC DISP_BUF2
        SJMP SHOW_10_LOOP

SHOW_ONES:
        MOV A, CALC_L
        MOV DISP_BUF3, A
        RET

; 维护模式下，数字键 8 的功能：把所有统计数据清零。
CLEAR_STATS:
        LCALL SAFE_CLOSE
        MOV STAT_P_L, #00H
        MOV STAT_P_H, #00H
        MOV STAT_G_L, #00H
        MOV STAT_G_H, #00H
        MOV STAT_K_L, #00H
        MOV STAT_K_H, #00H
        MOV STAT_H_L, #00H
        MOV STAT_H_H, #00H
        RET

; 设备上电自检流程。开机时显示 1234，持续一段时间后清屏。
POWER_ON_SELF_TEST:
        CLR KEY_SCAN_FLAG
        LCALL PROG_SHOW_CLEAR
        LCALL SELFTEST_SYNC_DIGITS
        LCALL SELFTEST_RUN_PROG_ONCE
        LCALL SELFTEST_SHOW_1234
        LCALL BUZZER_START_200MS
        MOV R7, #22
        LCALL SELFTEST_WAIT_TICKS

        MOV R0, #DISP_BLANK
        MOV R1, #DISP_BLANK
        MOV R2, #DISP_BLANK
        MOV R3, #DISP_BLANK
        LCALL DISPLAY_REFRESH_BUF
        LCALL PROG_SHOW_CLEAR
        RET

SELFTEST_SYNC_DIGITS:
        MOV R6, #01H

; 数码管所有都同步的显示相同数字从1-9
SELFTEST_SYNC_LOOP:
        MOV A, R6
        MOV R0, A
        MOV R1, A
        MOV R2, A
        MOV R3, A
        LCALL DISPLAY_REFRESH_BUF
        MOV R7, #18
        LCALL SELFTEST_WAIT_TICKS
        INC R6
        CJNE R6, #0AH, SELFTEST_SYNC_LOOP
        RET

; 进度灯测试
; 原理：每次循环点亮一个新的灯，同时保持之前的灯亮着。比如第一次是 0000 0001，第二次是 0000 0011，第三次是 0000 0111，以此类推。
SELFTEST_RUN_PROG_ONCE:
        MOV A, #07FH
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        MOV A, #0BFH
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        MOV A, #0DFH
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        MOV A, #0EFH
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        MOV A, #0F7H
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        MOV A, #0FBH
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        MOV A, #0FDH
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        MOV A, #0FEH
        LCALL PROG_OUT
        MOV R7, #12
        LCALL SELFTEST_WAIT_TICKS
        LCALL PROG_SHOW_CLEAR
        RET

SELFTEST_SHOW_1234:
        MOV R0, #01H
        MOV R1, #02H
        MOV R2, #03H
        MOV R3, #04H
        LCALL DISPLAY_REFRESH_BUF
        MOV R7, #30
        LCALL SELFTEST_WAIT_TICKS
        RET

SELFTEST_WAIT_TICKS:
        CLR KEY_SCAN_FLAG
SELFTEST_WAIT_ONE:
        JNB KEY_SCAN_FLAG, SELFTEST_WAIT_ONE
        CLR KEY_SCAN_FLAG
        DJNZ R7, SELFTEST_WAIT_ONE
        RET

        END
