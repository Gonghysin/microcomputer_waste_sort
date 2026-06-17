$include (common.inc)

        PUBLIC OPEN_PLASTIC, OPEN_GLASS, OPEN_KITCHEN, OPEN_HARM, DO_CLEAN, THROW_TRASH, SAFE_CLOSE
        EXTRN CODE (UPDATE_FLAGS, DISPLAY_REFRESH_BUF, DISPLAY_SHOW_FULL, DISPLAY_SHOW_ERROR)
        EXTRN CODE (BUZZER_START_1S)
        EXTRN CODE (PROG_SHOW_FULL, PROG_SHOW_CLEAR)

LID_SEG SEGMENT CODE
        RSEG LID_SEG

; 处理丢垃圾：分三种情况
;   1. 当前没有任何桶开着 -> 第一次打开塑料桶
;   2. 当前已经开着的就是塑料桶 -> 视为再投 1 袋
;   3. 塑料桶容量为 0 -> 提示满桶，不开盖
; LID_STAT: 0: 没有桶开着 1: 塑料桶开着 2: 玻璃桶开着 3: 厨余桶开着 4: 有害垃圾桶开着
OPEN_PLASTIC:
        MOV A, LID_STAT
        JZ OPEN_P_FIRST ; 如果 LID_STAT == 0，说明当前没有任何桶开着，视为第一次打开塑料桶
        CJNE A, #01H, OPEN_P_EXIT  ; 如果 LID_STAT != 1，说明当前开着的是别的桶，直接退出
        JZ PLASTIC_FULL ; 如果塑料桶容量为 0，提示满桶，不开盖

        ; 下面开始正常执行投一袋垃圾
        DEC R0
        MOV COUNT, #01H
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

OPEN_P_FIRST:
        MOV A, R0 ; 满桶提示
        JZ PLASTIC_FULL 
        MOV LID_STAT, #01H

        ; 设置定时器
        ; 把当前配置的开盖时间装入倒计时秒数。
        MOV A, LID_OPEN_SEC_CFG ; 主要看维护模式里面设置的开盖时间是多少秒
        MOV TMR_SEC, A
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H

        CLR LID_P_PIN ; 开盖 0 为开， 1 为关，所以这里要清零
        LCALL PROG_SHOW_FULL
        LCALL LID_REFRESH
        RET

PLASTIC_FULL: ; 容量为 0 时的处理
        MOV A, #01H
        LCALL DISPLAY_SHOW_FULL 
        LCALL BUZZER_START_1S ; 蜂鸣器响 1 秒

OPEN_P_EXIT:
        RET

OPEN_GLASS:
        MOV A, LID_STAT
        JZ OPEN_G_FIRST
        CJNE A, #02H, OPEN_G_EXIT
        MOV A, R1
        JZ GLASS_FULL
        DEC R1
        MOV COUNT, #01H
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

OPEN_G_FIRST:
        MOV A, R1
        JZ GLASS_FULL
        MOV LID_STAT, #02H
        MOV A, LID_OPEN_SEC_CFG
        MOV TMR_SEC, A
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_G_PIN
        LCALL PROG_SHOW_FULL
        LCALL LID_REFRESH
        RET

GLASS_FULL:
        MOV A, #02H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
OPEN_G_EXIT:
        RET

OPEN_KITCHEN:
        MOV A, LID_STAT
        JZ OPEN_K_FIRST
        CJNE A, #03H, OPEN_K_EXIT
        MOV A, R2
        JZ KITCHEN_FULL
        DEC R2
        MOV COUNT, #01H
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

OPEN_K_FIRST:
        MOV A, R2
        JZ KITCHEN_FULL
        MOV LID_STAT, #03H
        MOV A, LID_OPEN_SEC_CFG
        MOV TMR_SEC, A
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_K_PIN
        LCALL PROG_SHOW_FULL
        LCALL LID_REFRESH
        RET

KITCHEN_FULL:
        MOV A, #03H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
OPEN_K_EXIT:
        RET

OPEN_HARM:
        MOV A, LID_STAT
        JZ OPEN_H_FIRST
        CJNE A, #04H, OPEN_H_EXIT
        MOV A, R3
        JZ HARM_FULL
        DEC R3
        MOV COUNT, #01H
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

OPEN_H_FIRST:
        MOV A, R3
        JZ HARM_FULL
        MOV LID_STAT, #04H
        MOV A, LID_OPEN_SEC_CFG
        MOV TMR_SEC, A
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_H_PIN
        LCALL PROG_SHOW_FULL
        LCALL LID_REFRESH
        RET

HARM_FULL:
        MOV A, #04H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
OPEN_H_EXIT:
        RET

; 处理“开盖期间按数字键投放多袋”
; 在正常模式下按数字键时被调用的
; 前提： 当前已经有桶被打开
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
        MOV COUNT, A ; 事件码转为投放量

        MOV A, LID_STAT ; ：确认当前有桶开着
        CLR C 
        SUBB A, #01H ; 把 LID_STAT 转成从 0 开始的索引
        JC THROW_EXIT
        MOV B, A
        CLR C
        SUBB A, #04H
        JNC THROW_EXIT
        MOV A, B
        LCALL THROW_DISPATCH
        RET

; “超量投放”的统一异常出口
THROW_ERROR:
        LCALL DISPLAY_SHOW_ERROR
        LCALL BUZZER_START_1S
        LCALL SAFE_CLOSE

THROW_EXIT:
        RET

; 整个系统的统一关盖
SAFE_CLOSE:
        SETB LID_P_PIN
        SETB LID_G_PIN
        SETB LID_K_PIN
        SETB LID_H_PIN

        ; 清空当前开盖状态
        MOV LID_STAT, #00H

        ; 关盖时清零定时器
        MOV TMR_SEC, #00H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        LCALL PROG_SHOW_CLEAR
        RET

ADD_COUNT_TO_STATS:
        MOV A, LID_STAT
        CLR C
        SUBB A, #01H
        JC STAT_RET
        MOV B, A
        CLR C
        SUBB A, #04H
        JNC STAT_RET
        MOV A, B
        LCALL STAT_DISPATCH
STAT_RET:
        RET

; 根据当前开着的是哪个桶，把数字投放分发到对应桶的处理逻辑里。
THROW_DISPATCH:
        MOV B, #03H
        MUL AB
        MOV DPTR, #THROW_JT
        JMP @A+DPTR

THROW_JT:
        LJMP THROW_P_HANDLER
        LJMP THROW_G_HANDLER
        LJMP THROW_K_HANDLER
        LJMP THROW_H_HANDLER

THROW_P_HANDLER:
        MOV A, R0
        CLR C
        SUBB A, COUNT
        JC THROW_P_ERR
        MOV R0, A
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

THROW_P_ERR:
        MOV A, #01H
        SJMP THROW_ERROR

THROW_G_HANDLER:
        MOV A, R1
        CLR C
        SUBB A, COUNT
        JC THROW_G_ERR
        MOV R1, A
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

THROW_G_ERR:
        MOV A, #02H
        SJMP THROW_ERROR

THROW_K_HANDLER:
        MOV A, R2
        CLR C
        SUBB A, COUNT
        JC THROW_K_ERR
        MOV R2, A
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

THROW_K_ERR:
        MOV A, #03H
        SJMP THROW_ERROR

THROW_H_HANDLER:
        MOV A, R3
        CLR C
        SUBB A, COUNT
        JC THROW_H_ERR
        MOV R3, A
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

THROW_H_ERR:
        MOV A, #04H
        LJMP THROW_ERROR

; 投放统计
; 
STAT_DISPATCH:
        MOV B, #03H
        MUL AB
        MOV DPTR, #STAT_JT
        JMP @A+DPTR
; 决定给哪一类垃圾桶加统计
STAT_JT:
        LJMP STAT_ADD_P
        LJMP STAT_ADD_G
        LJMP STAT_ADD_K
        LJMP STAT_ADD_H

STAT_ADD_H:
        ; 统计变量是十六位
        ; 此处做十六位加法

        MOV A, STAT_H_L
        ADD A, COUNT
        MOV STAT_H_L, A

        MOV A, STAT_H_H
        ADDC A, #00H
        MOV STAT_H_H, A

        ; 显示上限为9999. 这里做显示上限判断
        ; 如果超过如果超过 9999，就直接把统计值固定为
        ; 判断原理： 9999 = 270FH
        MOV A, STAT_H_H
        CLR C
        SUBB A, #027H
        JC STAT_H_DONE
        JNZ STAT_H_SAT
        MOV A, STAT_H_L
        CLR C
        SUBB A, #00FH
        JC STAT_H_DONE
        JZ STAT_H_DONE
STAT_H_SAT:
        MOV STAT_H_H, #027H
        MOV STAT_H_L, #00FH
STAT_H_DONE:
        RET

STAT_ADD_P:
        MOV A, STAT_P_L
        ADD A, COUNT
        MOV STAT_P_L, A
        MOV A, STAT_P_H
        ADDC A, #00H
        MOV STAT_P_H, A
        MOV A, STAT_P_H
        CLR C
        SUBB A, #027H
        JC STAT_P_DONE
        JNZ STAT_P_SAT
        MOV A, STAT_P_L
        CLR C
        SUBB A, #00FH
        JC STAT_P_DONE
        JZ STAT_P_DONE
STAT_P_SAT:
        MOV STAT_P_H, #027H
        MOV STAT_P_L, #00FH
STAT_P_DONE:
        RET

STAT_ADD_G:
        MOV A, STAT_G_L
        ADD A, COUNT
        MOV STAT_G_L, A
        MOV A, STAT_G_H
        ADDC A, #00H
        MOV STAT_G_H, A
        MOV A, STAT_G_H
        CLR C
        SUBB A, #027H
        JC STAT_G_DONE
        JNZ STAT_G_SAT
        MOV A, STAT_G_L
        CLR C
        SUBB A, #00FH
        JC STAT_G_DONE
        JZ STAT_G_DONE
STAT_G_SAT:
        MOV STAT_G_H, #027H
        MOV STAT_G_L, #00FH
STAT_G_DONE:
        RET

STAT_ADD_K:
        MOV A, STAT_K_L
        ADD A, COUNT
        MOV STAT_K_L, A
        MOV A, STAT_K_H
        ADDC A, #00H
        MOV STAT_K_H, A
        MOV A, STAT_K_H
        CLR C
        SUBB A, #027H
        JC STAT_K_DONE
        JNZ STAT_K_SAT
        MOV A, STAT_K_L
        CLR C
        SUBB A, #00FH
        JC STAT_K_DONE
        JZ STAT_K_DONE
STAT_K_SAT:
        MOV STAT_K_H, #027H
        MOV STAT_K_L, #00FH
STAT_K_DONE:
        RET

LID_REFRESH:
        LCALL UPDATE_FLAGS
        LCALL DISPLAY_REFRESH_BUF
        RET

DO_CLEAN:
        LCALL SAFE_CLOSE
        MOV R0, #09H
        MOV R1, #09H
        MOV R2, #09H
        MOV R3, #09H
        LCALL LID_REFRESH
        RET

        END
