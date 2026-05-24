$include (common.inc)

        PUBLIC UPDATE_FLAGS

FLAGS_SEG SEGMENT CODE
        RSEG FLAGS_SEG

; 根据 R0~R3 是否为 0 更新“已满”指示灯（P0.0~P0.3）。
UPDATE_FLAGS:
        MOV A, R0
        JNZ UF0_NOT_FULL
        CLR FULL_P_PIN
        SJMP CHECK_R1

UF0_NOT_FULL:
        SETB FULL_P_PIN

CHECK_R1:
        MOV A, R1
        JNZ UF1_NOT_FULL
        CLR FULL_G_PIN
        SJMP CHECK_R2

UF1_NOT_FULL:
        SETB FULL_G_PIN

CHECK_R2:
        MOV A, R2
        JNZ UF2_NOT_FULL
        CLR FULL_K_PIN
        SJMP CHECK_R3

UF2_NOT_FULL:
        SETB FULL_K_PIN

CHECK_R3:
        MOV A, R3
        JNZ UF3_NOT_FULL
        CLR FULL_H_PIN
        RET

UF3_NOT_FULL:
        SETB FULL_H_PIN
        RET

        END
