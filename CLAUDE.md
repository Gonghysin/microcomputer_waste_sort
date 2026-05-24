# CLAUDE.md

This repository is a Keil uVision / A51 assembly project for an 8051-based
four-category smart trash-bin simulation.

## Build Target

- Keil project: `bin.uvproj`
- Current output hex: `Objects\bin.hex`
- Link map: `Listings\bin.m51`

The project is now split across modules. The old monolithic `bin.a51` source
has been removed and should not be used or loaded as the active program logic.

## Current Build Status

The source currently includes the restored full feature set: power-on self-test,
maintenance statistics views, and maintenance statistics clear. A successful
build produces `Objects\bin.hex` for Proteus.

## Source Modules

| File | Role |
| --- | --- |
| `main.a51` | Reset/interrupt vectors, startup, main loop, normal/maintenance event dispatch |
| `common.inc` | Shared RAM addresses, bit variables, constants, event codes |
| `init_device.a51` | C8051F310 peripheral, port, timer, oscillator initialization |
| `key.a51` | Matrix keyboard scan, debounce FSM, clean-key long-press maintenance event |
| `lid.a51` | Lid open/close, capacity decrement, statistics, safe close, clean reset |
| `timer_isr.a51` | Timer0 1 ms ISR, display/buzzer tasks, key scan tick, lid countdown |
| `int0_isr.a51` | INT0 early close interrupt |
| `display.a51` | Seven-segment display buffer and refresh logic |
| `flags.a51` | Full-capacity indicator output |
| `random.a51` | Pseudo-random capacity generation |
| `buzzer.a51` | Buzzer timing control |

## Notes

- Proteus should load `Objects\bin.hex` after a fresh successful build.
- `Objects\bin.obj`, `Objects\bin._ia`, and `Listings\bin.lst` were stale
  artifacts from the removed single-file source and are not part of the
  current build.
- Current key long-press handling is implemented in `key.a51`, not in any
  generated listing file. With the current Proteus matrix wiring, the clean /
  maintenance long-press key is physical `K1`.
