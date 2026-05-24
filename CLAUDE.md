# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

基于 8051 的四分类智能垃圾桶模拟系统（Keil uVision + A51 汇编）。

## 开发环境

- **IDE**: Keil uVision (PK51 编译器)
- **芯片**: AT89C51
- **晶振**: 24MHz (12T 模式)
- **输出**: `Objects/bin` (编译) / `Listings/bin.lst` (列表)

## 构建命令

```bash
# Keil uVision 中 Build Target (F7)
# 或使用命令行工具 (若有)
```

## 代码结构

```
bin.a51          # 主程序 (唯一源文件)
STARTUP.A51      # 启动代码 (Keil 提供)
```

### 核心模块 (bin.a51)

| 地址 | 功能 |
|------|------|
| 0000H | 复位向量 → START |
| 0003H | INT0 向量 → INT0_ISR (提前关盖) |
| 000BH | Timer0 向量 → TMR0_ISR (8秒倒计时) |

### RAM 变量

| 地址 | 名称 | 说明 |
|------|------|------|
| 30H | SEED | 随机数种子 |
| 32H | P_CNT | 塑料本次投放数 |
| 33H | G_CNT | 玻璃本次投放数 |
| 34H | K_CNT | 厨余本次投放数 |
| 35H | H_CNT | 有害本次投放数 |
| 36H-37H | TMR_MS_L/H | 毫秒计数器 |
| 38H | TMR_SEC | 剩余秒数(0-8) |
| 39H | LID_STAT | 当前开盖状态(0无/1-4对应桶) |

### I/O 映射

- **P0**: LED 进度条 (8灯，倒计时8秒依次熄灭)
- **P1.0-P1.3**: 桶盖电磁铁 (0=开)
- **P1.4-P1.7**: 溢出标志 (0=满)
- **P2.4-P2.7**: 投放按键
- **P2.3**: 清理键
- **P3.2**: INT0 提前关盖

### 关键子程序

- `RAND10` / `RAND9`: 伪随机数 (SEED × 17 + 23)
- `UPDATE_FLAGS`: 根据 R0-R3 更新溢出灯
- `INT0_ISR`: 下降沿触发，立即关盖
- `TMR0_ISR`: 1ms 中断，驱动 8 秒倒计时

### 进度表 (PROG_TBL)

8秒→0FFH，递减1秒灭一灯，0秒→000H。

## 注意事项

- 定时器重载值: TH0=0FCH, TL0=018H (1ms @ 12MHz 12T)
- 8秒 = 8000 次中断
- 容量扣减使用随机数 1-9，超出容量时归零并置溢出标志