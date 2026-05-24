$include (common.inc)

        PUBLIC BUZZER_INIT, BUZZER_START_1S, BUZZER_START_200MS, BUZZER_TASK_1MS

BUZZER_SEG SEGMENT CODE
        RSEG BUZZER_SEG

; 初始化蜂鸣器状态：关闭蜂鸣器并清零 1s 倒计时计数。
BUZZER_INIT:
        CLR BUZZ_FLAG
        CLR BUZZER_PIN
        MOV BUZZ_MS_L, #00H
        MOV BUZZ_MS_H, #00H
        RET

; 启动蜂鸣器鸣叫 1 秒（置高 BUZZER_PIN 并开始倒计时）。
BUZZER_START_1S:
        MOV BUZZ_MS_L, #0E8H
        MOV BUZZ_MS_H, #03H
        SETB BUZZ_FLAG
        SETB BUZZER_PIN
        RET

BUZZER_START_200MS:
        MOV BUZZ_MS_L, #0C8H
        MOV BUZZ_MS_H, #00H
        SETB BUZZ_FLAG
        SETB BUZZER_PIN
        RET

; 1ms 蜂鸣器任务：若已启动则递减倒计时，到期后关闭蜂鸣器。
BUZZER_TASK_1MS:
        JNB BUZZ_FLAG, BUZZ_EXIT
        MOV A, BUZZ_MS_L
        JNZ BUZZ_DEC_L
        MOV A, BUZZ_MS_H
        JZ BUZZ_DONE
        DEC BUZZ_MS_H

BUZZ_DEC_L:
        DEC BUZZ_MS_L
        SJMP BUZZ_EXIT

BUZZ_DONE:
        CLR BUZZ_FLAG
        CLR BUZZER_PIN

BUZZ_EXIT:
        RET

        END
