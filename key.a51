$include (common.inc)

        PUBLIC KEY_SCAN_RAW, KEY_FSM

KEY_SEG SEGMENT CODE
        RSEG KEY_SEG

KEY_SCAN_RAW:
        MOV P2, #0F0H
        MOV A, P2
        ANL A, #0F0H
        CJNE A, #0F0H, KSR_FIND_COL
        SJMP KSR_NONE

KSR_FIND_COL:
        JNB P2.4, KSR_COL0
        JNB P2.5, KSR_COL1
        JNB P2.6, KSR_COL2
        JNB P2.7, KSR_COL3
        SJMP KSR_NONE

KSR_COL0:
        MOV B, #00H
        SJMP KSR_SCAN_ROW

KSR_COL1:
        MOV B, #01H
        SJMP KSR_SCAN_ROW

KSR_COL2:
        MOV B, #02H
        SJMP KSR_SCAN_ROW

KSR_COL3:
        MOV B, #03H

KSR_SCAN_ROW:
        MOV P2, #0FEH
        LCALL KSR_COL_LOW
        JNC KSR_ROW1_CHK
        MOV A, B
        SJMP KSR_LOOKUP

KSR_ROW1_CHK:
        MOV P2, #0FDH
        LCALL KSR_COL_LOW
        JNC KSR_ROW2_CHK
        MOV A, #04H
        ADD A, B
        SJMP KSR_LOOKUP

KSR_ROW2_CHK:
        MOV P2, #0FBH
        LCALL KSR_COL_LOW
        JNC KSR_ROW3_CHK
        MOV A, #08H
        ADD A, B
        SJMP KSR_LOOKUP

KSR_ROW3_CHK:
        MOV P2, #0F7H
        LCALL KSR_COL_LOW
        JNC KSR_NONE
        MOV A, #0CH
        ADD A, B

KSR_LOOKUP:
        MOV DPTR, #KEY_MAP
        MOVC A, @A+DPTR
        MOV KEY_NOW, A
        MOV P2, #0FFH
        RET

KSR_NONE:
        MOV KEY_NOW, #NO_KEY
        MOV P2, #0FFH
        RET

KSR_COL_LOW:
        MOV A, B
        JZ KSR_CHK_C0
        CJNE A, #01H, KSR_CHK_C2
        JNB P2.5, KSR_COL_SET
        CLR C
        RET

KSR_CHK_C2:
        CJNE A, #02H, KSR_CHK_C3
        JNB P2.6, KSR_COL_SET
        CLR C
        RET

KSR_CHK_C3:
        JNB P2.7, KSR_COL_SET
        CLR C
        RET

KSR_CHK_C0:
        JNB P2.4, KSR_COL_SET
        CLR C
        RET

KSR_COL_SET:
        SETB C
        RET

KEY_FSM:
        MOV A, KEY_STATE
        CJNE A, #IDLE, KF_CHK_PRE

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

KF_CHK_PRE:
        CJNE A, #PRE_PRESS, KF_CHK_PRESS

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

KF_CHK_PRESS:
        CJNE A, #PRESS, KF_CHK_REL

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

KF_CHK_REL:
        CJNE A, #PRE_RELEASE, KF_CHK_LONG_DONE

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

KF_CHK_LONG_DONE:
        CJNE A, #LONG_DONE, KF_END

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

KEY_MAP:
        DB EV_PLASTIC
        DB EV_GLASS
        DB EV_KITCHEN
        DB EV_HARM
        DB EV_NUM1
        DB EV_NUM2
        DB EV_NUM3
        DB EV_CLEAN
        DB EV_NUM4
        DB EV_NUM5
        DB EV_NUM6
        DB EV_NONE
        DB EV_NUM7
        DB EV_NUM8
        DB EV_NUM9
        DB EV_NONE

        END
