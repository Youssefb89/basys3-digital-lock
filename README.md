# Basys-3 Digital Combination Lock

A two-player combination lock game written in VHDL for the Digilent Basys-3 FPGA board (Artix-7). One player sets a 4-bit code on the slide switches and locks it in. The other player tries to guess it.

## How to play

1. Set a 4-bit code on switches SW0 to SW3. The four seven-segment digits show the switch positions as 0s and 1s.
2. Press BTNU (up) to store the code and lock it.
3. The second player sets the switches to a guess. LED0 lights when the guess matches the stored code.
4. Press BTNC (center) at any time to reset the game and enter a new code.

## Design

- **Input handling:** Each push button passes through a two-stage flip-flop synchronizer, then rising-edge detection, so a held button triggers once.
- **Game state:** A `locked` flag and a 4-bit `code_reg`. BTNU stores the switches only while unlocked. BTNC clears both.
- **Display:** A 20-bit free-running counter multiplexes the four digits. Its top two bits pick the active digit, so each digit is on for about 2.6 ms at the 100 MHz clock. Segments and anodes are active-low.
- **Patterns:** The 0 and 1 glyphs are the constants `PATTERN_0` and `PATTERN_1`, so the display can be changed to show other characters.

## Project layout

| Path | Contents |
| --- | --- |
| `src/digital_lock.vhd` | Top-level entity and logic |
| `constraints/digital_lock.xdc` | Basys-3 pin assignments (clock, switches, buttons, display, LEDs) |

## Build and run

1. In Vivado, create an RTL project targeting the Basys-3 part (`xc7a35tcpg236-1`).
2. Add `src/digital_lock.vhd` as a design source and `constraints/digital_lock.xdc` as a constraints file.
3. Set `digital_lock` as the top module.
4. Run synthesis, implementation and bitstream generation.
5. Program the board from the Hardware Manager.

## Ideas for extending it

- Show YES or NO on the display after a guess
- Support longer codes using more switches
- Add a try counter on the remaining LEDs
# basys3-digital-lock
Two-player digital combination lock in VHDL for the Digilent Basys-3 FPGA board
