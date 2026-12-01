# RFID Door Lock with the 8085 Microprocessor

A door lock that opens with an RFID card, programmed in 8085 assembly language. An EM-18 RFID reader reads the card. The 8085 compares the card's ID with a list of authorised cards and controls a relay, two LEDs and a buzzer.

- **Authorised card:** the relay unlocks the door and the green LED turns on for 5 seconds.
- **Unknown card:** the red LED and the buzzer turn on for 1 second.

## Files

| File | What it is |
|---|---|
| `lock.asm` | The program for real hardware (8085 kit + 8251 + 8255 + EM-18 reader) |
| `lock_sim.asm` | The same card check without the hardware, for the GNUSim8085 simulator |

## Hardware

| Part | Job |
|---|---|
| 8085 microprocessor kit | Runs the program |
| EM-18 RFID reader (125 kHz) | Reads the card and sends its ID over serial (9600 baud) |
| 8251 USART | Receives the serial data from the reader |
| 8255 PPI | Drives the outputs |
| Relay module + transistor driver | Switches the door lock (solenoid or electric strike) |
| Green LED, red LED, buzzer | Show the result |

### I/O map

| Device | Address | Use |
|---|---|---|
| 8255 Port A | `00H` | Outputs (see below) |
| 8255 Control | `03H` | Set to `80H`: all ports output, mode 0 |
| 8251 Data | `10H` | Card bytes from the reader |
| 8251 Control / Status | `11H` | Setup, and bit 1 (RxRDY) tells when a byte has arrived |

| Port A pin | Connected to |
|---|---|
| PA0 | Relay driver (1 = unlocked) |
| PA1 | Green LED |
| PA2 | Red LED |
| PA3 | Buzzer |

The 8251 is set to 8 data bits, no parity, 1 stop bit and a ×16 clock (mode word `4EH`). For 9600 baud it needs a 153.6 kHz clock on RxC. Connect the reader's TX pin to the 8251's RxD pin.

Change the addresses in `lock.asm` if your kit maps the chips differently. The program starts at `2000H`, which is user RAM on most 8085 trainer kits.

## How the program works

```mermaid
flowchart TD
    A[Start: set up stack, 8255 and 8251] --> B[Wait for a card]
    B --> C[Read 12 bytes from the 8251 into BUFFER]
    C --> D{Same as a card in CARD_TABLE?}
    D -- Yes --> E[Relay + green LED on] --> F[Wait 5 s] --> H[All outputs off]
    D -- No --> G[Red LED + buzzer on] --> I[Wait 1 s] --> H
    H --> B
```

- `READ_CARD` waits until the 8251 status bit RxRDY is set, then stores each byte. An EM-18 sends 12 ASCII characters per card: 10 for the ID and 2 for the checksum.
- `CHECK_CARD` compares the 12 bytes with each entry in `CARD_TABLE`. It stops at the first different byte and moves on to the next card.
- `DELAY_100MS` counts down 12,800 times. Each loop takes 24 T-states, so at 3.072 MHz that's 100 ms. `DELAY_1S` and `DELAY_5S` repeat it.

## Add your own cards

1. Run `lock.asm` and scan your card.
2. Read the 12 bytes at `2100H` (BUFFER) on the kit. That's your card's ID.
3. Put those 12 bytes in `CARD_TABLE`, and set `NUM_CARDS` to the number of cards.

The two IDs in the table now are examples.

## Try it in the simulator

1. Install [GNUSim8085](https://gnusim8085.github.io/).
2. Open `lock_sim.asm`, click **Assemble**, then **Execute**.
3. Look at memory address `2200H`:
   - `01H` means the card was accepted. Port `00H` shows `03H` (relay + green LED).
   - `00H` means the card was rejected. Port `00H` shows `0CH` (red LED + buzzer).
4. Change a byte of `TEST_CARD` and run it again to see a rejected card.

## Test results

Both programs were run on an 8085 instruction-level emulator:

| Test | Result |
|---|---|
| Authorised card 1 | `01H`, port A = `03H` (unlocked) |
| Authorised card 2 | `01H`, port A = `03H` (unlocked) |
| Unknown card | `00H`, port A = `0CH` (denied) |
| Card with only the last character different | `00H`, port A = `0CH` (denied) |
| Unlock time at 3.072 MHz | 5.0 s |
| Denied signal time at 3.072 MHz | 1.0 s |

## Author

Prithak Luitel · [LinkedIn](https://www.linkedin.com/in/prithakluitel/)
