;------------------------------------
;-  Generated Initialization File  --
;------------------------------------

$NOMOD51
$include (E:\programs\vscode_programs\C8051F310.INC)

        PUBLIC Init_Device

INIT SEGMENT CODE
        RSEG INIT

; 初始化 PCA 外设相关寄存器到默认状态。
PCA_Init:
        ANL  PCA0MD, #0BFH
        MOV  PCA0MD, #000H
        RET

; 初始化定时器模式寄存器（TMOD）到预期配置。
Timer_Init:
        MOV  TMOD, #001H
        RET

; 初始化端口输出模式与交叉开关（XBR）配置。
Port_IO_Init:
        MOV  P0MDOUT, #000H
        MOV  P1MDOUT, #0FFH
        MOV  P3MDOUT, #0FBH
        MOV  XBR1, #040H
        RET

; 初始化内部振荡器配置寄存器（OSCICN）。
Oscillator_Init:
        MOV  OSCICN, #083H
        RET

; 设备初始化总入口：依次完成 PCA/Timer/IO/时钟 等外设初始化。
Init_Device:
        LCALL PCA_Init
        LCALL Timer_Init
        LCALL Port_IO_Init
        LCALL Oscillator_Init
        RET

        END
