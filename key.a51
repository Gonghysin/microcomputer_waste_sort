$include (common.inc)

        PUBLIC KEY_SCAN_RAW, KEY_FSM

KEY_SEG SEGMENT CODE
        RSEG KEY_SEG

; 矩阵键盘扫描
; 扫描结果放在 KEY_NOW
KEY_SCAN_RAW:
        MOV R7, #00H ; R7: “当前扫描到第几行”的索引
        
KSR_SCAN_ROW:
        MOV A, R7
        MOV DPTR, #KSR_ROW_DRIVE_TBL
        MOVC A, @A+DPTR
        MOV P2, A

        LCALL KSR_GET_COL_INDEX
        CJNE A, #NO_KEY, KSR_ROW_HIT

        ; 下一行
        INC R7
        CJNE R7, #04H, KSR_SCAN_ROW
        SJMP KSR_NONE

KSR_ROW_HIT: ; 计算矩阵索引。 公式： A = row_index * 4 + col_index
        MOV B, A
        MOV A, R7
        RL A
        RL A
        ADD A, B

;  用 KEY_MAP 把矩阵位置映射成事件码
KSR_LOOKUP: 
        MOV DPTR, #KEY_MAP
        MOVC A, @A+DPTR
        MOV KEY_NOW, A ; 最终的事件码放在 KEY_NOW
        MOV P2, #0FFH ; 把 P2 恢复成 0FFH，结束扫描
        RET

KSR_NONE:
        MOV KEY_NOW, #NO_KEY
        MOV P2, #0FFH
        RET

; 读取列输入，判断有没有键按下
KSR_GET_COL_INDEX:
        MOV A, P2
        ANL A, #0F0H
        SWAP A
        ANL A, #0FH
        MOV DPTR, #KSR_COL_INDEX_TBL
        MOVC A, @A+DPTR ; A = 列号 0~3
        RET

; 行扫描电平拉低表格
;   - 每次只把一行拉低
;   - 其他行保持高电平
KSR_ROW_DRIVE_TBL:
        DB 0FEH
        DB 0FDH
        DB 0FBH
        DB 0F7H

KSR_COL_INDEX_TBL:
        DB NO_KEY     ; 0
        DB NO_KEY     ; 1
        DB NO_KEY     ; 2
        DB NO_KEY     ; 3
        DB NO_KEY     ; 4
        DB NO_KEY     ; 5
        DB NO_KEY     ; 6
        DB 03H        ; 7  -> col3
        DB NO_KEY     ; 8
        DB NO_KEY     ; 9
        DB NO_KEY     ; A
        DB 02H        ; B  -> col2
        DB NO_KEY     ; C
        DB 01H        ; D  -> col1
        DB 00H        ; E  -> col0
        DB NO_KEY     ; F  -> none

; 按键状态机入口
; 主要用于按键消抖
KEY_FSM:
        MOV A, KEY_STATE
        LCALL KEY_STATE_DISPATCH
        RET

KF_IDLE:
        MOV A, KEY_NOW
        CJNE A, #NO_KEY, KF_IDLE_DOWN
        RET

KF_IDLE_DOWN:
        MOV KEY_LAST, A
        MOV KEY_CNT, #00H
        MOV KEY_HOLD, #00H
        CLR KEY_LONG_FLAG
        MOV KEY_STATE, #PRE_PRESS
        RET

; 按键预按下状态，主要用于消抖
;   如果连续稳定检测到同一个键达到了 DEB_TH 次，就认为：

;   - 这个键真的按下了
;   - 状态切到 PRESS
KF_PRE:
        MOV A, KEY_NOW
        CJNE A, KEY_LAST, KF_PRE_BOUNCE
        INC KEY_CNT
        MOV A, KEY_CNT
        CJNE A, #DEB_TH, KF_PRE_EXIT
        MOV KEY_STATE, #PRESS
        MOV KEY_CNT, #00H
        MOV KEY_HOLD, #00H

KF_PRE_EXIT:
        RET

KF_PRE_BOUNCE:
        MOV A, KEY_NOW
        CJNE A, #NO_KEY, KF_PRE_CHANGE
        MOV KEY_STATE, #IDLE
        MOV KEY_CNT, #00H
        MOV KEY_HOLD, #00H
        CLR KEY_LONG_FLAG
        RET

KF_PRE_CHANGE:
        MOV KEY_LAST, A
        MOV KEY_CNT, #00H
        MOV KEY_HOLD, #00H
        CLR KEY_LONG_FLAG
        RET

KF_PRESS:
        MOV A, KEY_NOW
        CJNE A, #NO_KEY, KF_PRESS_HOLD
        MOV KEY_STATE, #PRE_RELEASE
        MOV KEY_CNT, #00H
        RET

KF_PRESS_HOLD:
        MOV A, KEY_LAST
        CJNE A, #EV_CLEAN, KF_PRESS_EXIT
        JB KEY_LONG_FLAG, KF_PRESS_EXIT
        MOV A, KEY_HOLD
        CJNE A, #0FFH, KF_HOLD_INC
        SJMP KF_PRESS_EXIT

KF_HOLD_INC:
        INC KEY_HOLD
        MOV A, KEY_HOLD
        CLR C
        SUBB A, #LONG_TH
        JC KF_PRESS_EXIT
        MOV KEY_EVENT, #EV_MAINT
        SETB KEY_LONG_FLAG
        MOV KEY_STATE, #LONG_DONE
        MOV KEY_CNT, #00H

KF_PRESS_EXIT:
        RET

KF_REL:
        MOV A, KEY_NOW
        CJNE A, #NO_KEY, KF_REL_BOUNCE
        INC KEY_CNT
        MOV A, KEY_CNT
        CJNE A, #DEB_TH, KF_REL_EXIT
        JB KEY_LONG_FLAG, KF_REL_CLEAR

        MOV KEY_EVENT, KEY_LAST

KF_REL_CLEAR:
        MOV KEY_STATE, #IDLE
        MOV KEY_CNT, #00H
        MOV KEY_LAST, #NO_KEY
        MOV KEY_HOLD, #00H
        CLR KEY_LONG_FLAG
        RET

KF_REL_EXIT:
        RET

KF_REL_BOUNCE:
        MOV KEY_STATE, #PRESS
        MOV KEY_CNT, #00H
        RET

KF_LONG_DONE:
        MOV A, KEY_NOW
        CJNE A, #NO_KEY, KF_LONG_STILL_DOWN
        INC KEY_CNT
        MOV A, KEY_CNT
        CJNE A, #DEB_TH, KF_LONG_EXIT
        MOV KEY_STATE, #IDLE
        MOV KEY_CNT, #00H
        MOV KEY_LAST, #NO_KEY
        MOV KEY_HOLD, #00H
        CLR KEY_LONG_FLAG
        RET

KF_LONG_STILL_DOWN:
        MOV KEY_CNT, #00H

KF_LONG_EXIT:
        RET

KF_END:
        RET

; 按键状态跳转表
KEY_STATE_DISPATCH: 
        MOV B, A
        CLR C
        SUBB A, #05H
        JNC KF_END
        MOV A, B
        MOV B, #03H
        MUL AB
        MOV DPTR, #KEY_STATE_JT
        JMP @A+DPTR

KEY_STATE_JT:
        LJMP KF_IDLE
        LJMP KF_PRE
        LJMP KF_PRESS
        LJMP KF_REL
        LJMP KF_LONG_DONE

; 矩阵位置映射成事件码
KEY_MAP:
        DB EV_NONE      ; row0 col0 = K0  = 0
        DB EV_NUM4      ; row0 col1 = K4  = 4
        DB EV_NUM8      ; row0 col2 = K8  = 8
        DB EV_KITCHEN   ; row0 col3 = K12 = F3
        DB EV_NUM1      ; row1 col0 = K1  = 1
        DB EV_NUM5      ; row1 col1 = K5  = 5
        DB EV_NUM9      ; row1 col2 = K9  = 9
        DB EV_HARM      ; row1 col3 = K13 = F4
        DB EV_NUM2      ; row2 col0 = K2  = 2
        DB EV_NUM6      ; row2 col1 = K6  = 6
        DB EV_PLASTIC   ; row2 col2 = K10 = F1
        DB EV_NONE      ; row2 col3 = K14 = F5
        DB EV_NUM3      ; row3 col0 = K3  = 3
        DB EV_NUM7      ; row3 col1 = K7  = 7
        DB EV_GLASS     ; row3 col2 = K11 = F2
        DB EV_CLEAN     ; row3 col3 = K15 = F6

        END
