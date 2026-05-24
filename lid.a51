$include (common.inc)

        PUBLIC OPEN_PLASTIC, OPEN_GLASS, OPEN_KITCHEN, OPEN_HARM, DO_CLEAN, THROW_TRASH, SAFE_CLOSE
        EXTRN CODE (UPDATE_FLAGS, DISPLAY_REFRESH_BUF, DISPLAY_SHOW_FULL, DISPLAY_SHOW_ERROR)
        EXTRN CODE (BUZZER_START_1S)
        EXTRN CODE (PROG_SHOW_FULL, PROG_SHOW_CLEAR)

LID_SEG SEGMENT CODE
        RSEG LID_SEG

OPEN_PLASTIC:
        MOV A, LID_STAT
        JZ OPEN_P_FIRST
        CJNE A, #01H, OPEN_P_EXIT
        MOV A, R0
        JZ PLASTIC_FULL
        DEC R0
        MOV COUNT, #01H
        LCALL ADD_COUNT_TO_STATS
        LCALL LID_REFRESH
        RET

OPEN_P_FIRST:
        MOV A, R0
        JZ PLASTIC_FULL
        MOV LID_STAT, #01H
        MOV A, LID_OPEN_SEC_CFG
        MOV TMR_SEC, A
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        CLR LID_P_PIN
        LCALL PROG_SHOW_FULL
        LCALL LID_REFRESH
        RET

PLASTIC_FULL:
        MOV A, #01H
        LCALL DISPLAY_SHOW_FULL
        LCALL BUZZER_START_1S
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

THROW_CHK_G:
        CJNE A, #02H, THROW_CHK_K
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

THROW_CHK_K:
        CJNE A, #03H, THROW_H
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

THROW_H:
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

THROW_ERROR:
        LCALL DISPLAY_SHOW_ERROR
        LCALL BUZZER_START_1S
        LCALL SAFE_CLOSE

THROW_EXIT:
        RET

SAFE_CLOSE:
        SETB LID_P_PIN
        SETB LID_G_PIN
        SETB LID_K_PIN
        SETB LID_H_PIN
        MOV LID_STAT, #00H
        MOV TMR_SEC, #00H
        MOV TMR_MS_L, #00H
        MOV TMR_MS_H, #00H
        LCALL PROG_SHOW_CLEAR
        RET

ADD_COUNT_TO_STATS:
        MOV A, LID_STAT
        CJNE A, #01H, STAT_CHK_G
        LCALL STAT_ADD_P
        RET

STAT_CHK_G:
        CJNE A, #02H, STAT_CHK_K
        LCALL STAT_ADD_G
        RET

STAT_CHK_K:
        CJNE A, #03H, STAT_ADD_H
        LCALL STAT_ADD_K
        RET

STAT_ADD_H:
        MOV A, STAT_H_L
        ADD A, COUNT
        MOV STAT_H_L, A
        MOV A, STAT_H_H
        ADDC A, #00H
        MOV STAT_H_H, A
        MOV A, STAT_H_H
        CLR C
        SUBB A, #027H
        JC STAT_RET
        JNZ STAT_H_SAT
        MOV A, STAT_H_L
        CLR C
        SUBB A, #00FH
        JC STAT_RET
        JZ STAT_RET
STAT_H_SAT:
        MOV STAT_H_H, #027H
        MOV STAT_H_L, #00FH
STAT_RET:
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
