# 8-bit Sequential Multiplier in Verilog

[![simulation](https://github.com/vantohi923/sequential-multiplier-verilog/actions/workflows/simulation.yml/badge.svg)](https://github.com/vantohi923/sequential-multiplier-verilog/actions/workflows/simulation.yml)

A circuit that multiplies two unsigned 8-bit numbers using only **additions and shifts**, the way you would multiply on paper. It is split into a **datapath** and a **one-hot control unit**, and simulated for **all 65,536 pairs of operands**.

![Simulation of 11 x 13 = 143](docs/waveform.svg)

*Simulation of 11 × 13. The product builds up as 11 → 55 → 143.*

## Highlights

- **Datapath and control kept separate**: one module does the arithmetic, the other decides what happens next.
- **One-hot state machine**: 10 states, one flip-flop per state, with short next-state equations.
- **Exhaustive testbench**: checks every product and its exact latency, and stops at the first error.
- **Automatic simulation**: GitHub Actions runs the testbench on every push.

## Project structure

```
sequential-multiplier-verilog/
├── src/
│   ├── multiplier.v          # top module, connects the two parts
│   ├── control_fsm.v         # control unit: one-hot state machine
│   └── datapath.v            # registers, adder and bit counter
├── sim/
│   └── multiplier_tb.v       # self-checking testbench
├── docs/
│   └── waveform.svg          # simulation of 11 × 13
└── .github/workflows/
    └── simulation.yml        # runs the testbench on every push
```

## How it works

For each bit of `b`, starting with the least significant one:

1. if the bit is 1, add `a` to the product;
2. shift `a` left and `b` right, to move on to the next bit.

For 11 × 13, where 13 is `1101` in binary:

| Bit of `b` | Value | Shifted `a` | Product |
|:---:|:---:|:---:|:---:|
| 0 | 1 | 11 | 0 + 11 = **11** |
| 1 | 0 | 22 | 11 |
| 2 | 1 | 44 | 11 + 44 = **55** |
| 3 | 1 | 88 | 55 + 88 = **143** |
| 4 to 7 | 0 | – | 143 |

### Architecture

```mermaid
flowchart LR
    S([start]) --> C
    C["<b>control_fsm</b><br/>one-hot state machine"]
    D["<b>datapath</b><br/>registers, adder, counter"]
    C -- "init, add, shift" --> D
    D -- "a_zero, b_zero, b0, last" --> C
    AB([a, b]) --> D
    D --> P([product])
    C --> R([done])
```

### Control unit

```mermaid
stateDiagram-v2
    direction LR
    S0: S0 idle
    S1: S1 init
    S2: S2 a = 0?
    S3: S3 b = 0?
    S4: S4 bit = 1?
    S5: S5 add
    S6: S6 shift
    S7: S7 last bit?
    S8: S8 done
    S9: S9 wait
    [*] --> S0
    S0 --> S1: start
    S1 --> S2
    S2 --> S3: no
    S2 --> S8: yes
    S3 --> S4: no
    S3 --> S8: yes
    S4 --> S5: yes
    S4 --> S6: no
    S5 --> S6
    S6 --> S7
    S7 --> S4: no
    S7 --> S8: yes
    S8 --> S9
    S9 --> S0: start = 0
```

## Interface

| Port | Direction | Width | Description |
|------|:---------:|:-----:|-------------|
| `clk` | in | 1 | clock, rising edge |
| `reset` | in | 1 | synchronous reset, active high |
| `start` | in | 1 | starts a multiplication |
| `a`, `b` | in | 8 | unsigned operands |
| `product` | out | 16 | result, valid while `done` is 1 |
| `done` | out | 1 | the result is ready |

Keep `a` and `b` stable for one more clock cycle after `start` is accepted. Lower `start` before beginning another multiplication.

## Latency

Clock cycles from the edge that accepts `start` until `done` rises:

| Case | Cycles |
|------|:------:|
| `a = 0` | 2 |
| `b = 0`, `a ≠ 0` | 3 |
| otherwise | 27 + number of 1 bits in `b` (28 to 35) |

Each bit takes 3 cycles, plus one more when an addition is needed.

## Running the simulation

With [Icarus Verilog](https://github.com/steveicarus/iverilog), from the project folder:

```sh
iverilog -g2005 -o multiplier.vvp src/control_fsm.v src/datapath.v src/multiplier.v sim/multiplier_tb.v
vvp -N multiplier.vvp
```

Expected output:

```
65536 products checked, latency 2 to 35 cycles
All tests passed
```

Add `+wave` to the second command to save the 11 × 13 example to `wave.vcd`, which can be opened in GTKWave.

The testbench also checks that the state stays one-hot, that the result is held while `start` is 1, and that a reset aborts a multiplication in progress.

## Limitations and next steps

The design has been verified in simulation only, not on an FPGA board.

- [ ] Configurable operand width
- [ ] Faster version that processes one bit per clock cycle
- [ ] Area and speed comparison of both versions with the built-in `*` operator

## License

[MIT](LICENSE)
