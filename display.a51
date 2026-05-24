$include (common.inc)

        PUBLIC DISPLAY_INIT, DISPLAY_REFRESH_BUF, DISPLAY_FSM
        PUBLIC DISPLAY_TASK_1MS, DISPLAY_SHOW_FULL, DISPLAY_SHOW_ERROR

DISPLAY_SEG SEGMENT CODE
        RSEG DISPLAY_SEG

; Initialize display state and copy the current values into the display buffer.
DISPLAY_INIT:
        MOV DISP_STATE, #DISP_DIG0
        MOV BLINK_TICK, #00H
        SETB BLINK_FLAG
        CLR ERR_FLAG
        MOV ERR_MS_L, #00H
        MOV ERR_MS_H, #00H
        LCALL DISPLAY_REFRESH_BUF
        RET

; Copy the logical values to the 4-digit display buffer.
DISPLAY_REFRESH_BUF:
        MOV DISP_BUF0, R0
        MOV DISP_BUF1, R1
        MOV DISP_BUF2, R2
        MOV DISP_BUF3, R3
        RET

; Input: A = digit number 1..4. Shows F on that digit for 1 second.
DISPLAY_SHOW_FULL:
        MOV ERR_DIG, A
        MOV ERR_CODE, #DISP_FULL
        MOV ERR_MS_L, #0E8H
        MOV ERR_MS_H, #03H
        SETB ERR_FLAG
        RET

; Input: A = digit number 1..4. Shows E on that digit for 1 second.
DISPLAY_SHOW_ERROR:
        MOV ERR_DIG, A
        MOV ERR_CODE, #DISP_ERROR
        MOV ERR_MS_L, #0E8H
        MOV ERR_MS_H, #03H
        SETB ERR_FLAG
        RET

; 1ms display task: update blink timing and temporary error/full overlay timing.
DISPLAY_TASK_1MS:
        INC BLINK_TICK
        MOV A, BLINK_TICK
        CJNE A, #100, DISP_TASK_ERR
        MOV BLINK_TICK, #00H
        CPL BLINK_FLAG

DISP_TASK_ERR:
        JNB ERR_FLAG, DISP_TASK_EXIT
        MOV A, ERR_MS_L
        JNZ DISP_ERR_DEC_L
        MOV A, ERR_MS_H
        JZ DISP_ERR_DONE
        DEC ERR_MS_H

DISP_ERR_DEC_L:
        DEC ERR_MS_L
        SJMP DISP_TASK_EXIT

DISP_ERR_DONE:
        CLR ERR_FLAG
        LCALL DISPLAY_REFRESH_BUF

DISP_TASK_EXIT:
        RET

; Dynamic scan state machine:
; 1. Blank the segment bus.
; 2. Read one digit from the display buffer.
; 3. Apply error/blink overlay to that logical digit.
; 4. Select the target digit.
; 5. Output the segment code.
; 6. Advance to the next digit.
DISPLAY_FSM:
        LCALL DISP_BLANK_HW
        MOV A, DISP_STATE
        CJNE A, #DISP_DIG0, DISP_LOAD_1
        MOV A, DISP_BUF0
        SJMP DISP_VALUE_READY

DISP_LOAD_1:
        CJNE A, #DISP_DIG1, DISP_LOAD_2
        MOV A, DISP_BUF1
        SJMP DISP_VALUE_READY

DISP_LOAD_2:
        CJNE A, #DISP_DIG2, DISP_LOAD_3
        MOV A, DISP_BUF2
        SJMP DISP_VALUE_READY

DISP_LOAD_3:
        MOV A, DISP_BUF3

DISP_VALUE_READY:

        MOV B, DISP_STATE
        INC B
        LCALL DISP_APPLY_MODE

        PUSH ACC
        MOV A, DISP_STATE
        LCALL DISP_SELECT
        POP ACC

        LCALL DISP_OUT_CODE
        LCALL DISP_NEXT_STATE
        RET

; Input: A = logical digit code, B = digit number 1..4.
; Output: A = final logical digit code after applying temporary override and blink.
DISP_APPLY_MODE:
        JNB ERR_FLAG, DISP_CHECK_BLINK
        PUSH ACC
        MOV A, ERR_DIG
        CJNE A, B, DISP_ERR_OTHER_DIG
        POP ACC
        MOV A, ERR_CODE
        RET

DISP_ERR_OTHER_DIG:
        POP ACC

DISP_CHECK_BLINK:
        PUSH ACC
        MOV A, LID_STAT
        JZ DISP_RESTORE_CODE
        CJNE A, B, DISP_RESTORE_CODE
        JB BLINK_FLAG, DISP_RESTORE_CODE
        POP ACC
        MOV A, #DISP_BLANK
        RET

DISP_RESTORE_CODE:
        POP ACC
        RET

; Input: A = scan state 0..3.
; Select exactly one digit through the 74HC139 address lines.
DISP_SELECT:
        JZ DISP_SEL_3
        CJNE A, #DISP_DIG1, DISP_SEL_CHK_2
        SETB DISP_SEL_B
        CLR DISP_SEL_A
        RET

DISP_SEL_CHK_2:
        CJNE A, #DISP_DIG2, DISP_SEL_0
        CLR DISP_SEL_B
        SETB DISP_SEL_A
        RET

DISP_SEL_3:
        SETB DISP_SEL_A
        SETB DISP_SEL_B
        RET

DISP_SEL_0:
        CLR DISP_SEL_A
        CLR DISP_SEL_B
        RET

; Input: A = logical digit code.
; Output the corresponding segment pattern onto P1.
DISP_OUT_CODE:
        MOV DPTR, #SEG_TBL
        MOVC A, @A+DPTR
        MOV P1, A
        RET

; Blank the segment bus before switching the selected digit.
DISP_BLANK_HW:
        MOV P1, #00H
        RET

; Advance scan state 0 -> 1 -> 2 -> 3 -> 0.
DISP_NEXT_STATE:
        INC DISP_STATE
        MOV A, DISP_STATE
        CJNE A, #04H, DISP_NEXT_EXIT
        MOV DISP_STATE, #DISP_DIG0

DISP_NEXT_EXIT:
        RET

SEG_TBL:
        DB 0FCH     ; 0
        DB 060H     ; 1
        DB 0DAH     ; 2
        DB 0F2H     ; 3
        DB 066H     ; 4
        DB 0B6H     ; 5
        DB 0BEH     ; 6
        DB 0E0H     ; 7
        DB 0FEH     ; 8
        DB 0E6H     ; 9
        DB 000H     ; blank
        DB 08EH     ; F
        DB 09EH     ; E

        END
