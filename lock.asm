; ============================================================
;  RFID Door Lock using the Intel 8085 microprocessor
; ------------------------------------------------------------
;  An EM-18 RFID reader sends the 12-character ID of a card
;  through an 8251 USART. The program compares it with a list
;  of authorised cards:
;    - match    : unlock the door (relay) and light the green LED for 5 s
;    - no match : light the red LED and sound the buzzer for 1 s
;
;  Hardware (I/O mapped):
;    8255 PPI   Port A = 00H, Port B = 01H, Port C = 02H, Control = 03H
;      PA0 -> relay driver (1 = door unlocked)
;      PA1 -> green LED
;      PA2 -> red LED
;      PA3 -> buzzer
;    8251 USART Data = 10H, Control/Status = 11H
;      RxD <- EM-18 TX (9600 baud, 8 data bits, no parity, 1 stop bit)
;      Needs a 153.6 kHz clock on RxC for 9600 baud with the x16 setting.
;
;  Memory: program at 2000H (user RAM on most 8085 trainer kits),
;          card buffer at 2100H, stack top at 27FFH.
;          Change these to match your kit.
;  Clock:  delays assume a 3.072 MHz 8085 clock (6.144 MHz crystal).
; ============================================================

PPI_PA      EQU 00H
PPI_CTRL    EQU 03H
USART_DATA  EQU 10H
USART_CTRL  EQU 11H

CARD_LEN    EQU 0CH         ; an EM-18 card ID is 12 ASCII characters
NUM_CARDS   EQU 02H         ; number of authorised cards in the table
BUFFER      EQU 2100H       ; the card that was just read is stored here

OUT_IDLE    EQU 00H         ; everything off, door locked
OUT_GRANT   EQU 03H         ; relay + green LED
OUT_DENY    EQU 0CH         ; red LED + buzzer

            ORG 2000H

START:      LXI SP, 27FFH       ; set up the stack
            MVI A, 80H          ; 8255: all ports output, mode 0
            OUT PPI_CTRL
            MVI A, OUT_IDLE
            OUT PPI_PA          ; door locked, LEDs off
            CALL USART_INIT

MAIN:       CALL READ_CARD      ; wait for a card, store its ID in BUFFER
            CALL CHECK_CARD     ; A = 01H if authorised, 00H if not
            CPI 01H
            JZ GRANT

DENY:       MVI A, OUT_DENY
            OUT PPI_PA
            CALL DELAY_1S
            MVI A, OUT_IDLE
            OUT PPI_PA
            JMP MAIN

GRANT:      MVI A, OUT_GRANT
            OUT PPI_PA
            CALL DELAY_5S
            MVI A, OUT_IDLE
            OUT PPI_PA
            JMP MAIN

; ------------------------------------------------------------
; USART_INIT: reset the 8251 and set it to 8N1, x16 clock
; ------------------------------------------------------------
USART_INIT: MVI A, 00H          ; three dummy writes + internal reset,
            OUT USART_CTRL      ; so the 8251 starts in a known state
            OUT USART_CTRL
            OUT USART_CTRL
            MVI A, 40H          ; internal reset
            OUT USART_CTRL
            MVI A, 4EH          ; mode: 1 stop bit, no parity, 8 bits, x16
            OUT USART_CTRL
            MVI A, 37H          ; command: RTS, error reset, RxE, DTR, TxEN
            OUT USART_CTRL
            RET

; ------------------------------------------------------------
; READ_CARD: receive CARD_LEN bytes from the reader into BUFFER
; uses A, C, H, L
; ------------------------------------------------------------
READ_CARD:  LXI H, BUFFER
            MVI C, CARD_LEN
RC_WAIT:    IN USART_CTRL       ; read the status register
            ANI 02H             ; bit 1 = RxRDY (a byte has arrived)
            JZ RC_WAIT
            IN USART_DATA
            MOV M, A            ; store the byte
            INX H
            DCR C
            JNZ RC_WAIT
            RET

; ------------------------------------------------------------
; CHECK_CARD: compare BUFFER with every card in CARD_TABLE
; returns A = 01H on a match, A = 00H otherwise
; uses A, B, C, D, E, H, L
; ------------------------------------------------------------
CHECK_CARD: LXI D, CARD_TABLE   ; DE -> first authorised card
            MVI B, NUM_CARDS
CC_NEXT:    LXI H, BUFFER       ; HL -> card that was read
            MVI C, CARD_LEN
            PUSH D              ; remember where this table entry starts
CC_LOOP:    LDAX D              ; A = byte from the table
            CMP M               ; compare with the byte that was read
            JNZ CC_DIFF
            INX D
            INX H
            DCR C
            JNZ CC_LOOP
            POP D               ; all 12 bytes matched
            MVI A, 01H
            RET
CC_DIFF:    POP D               ; back to the start of this entry
            MOV A, E            ; DE = DE + CARD_LEN (next entry)
            ADI CARD_LEN
            MOV E, A
            MOV A, D
            ACI 00H
            MOV D, A
            DCR B
            JNZ CC_NEXT
            MVI A, 00H          ; no card matched
            RET

; ------------------------------------------------------------
; Delays (3.072 MHz clock)
; DELAY_100MS: 12800 loops x 24 T-states = 307200 T = 100 ms
; ------------------------------------------------------------
DELAY_100MS: LXI D, 3200H
D100_LOOP:  DCX D               ; 6 T
            MOV A, D            ; 4 T
            ORA E               ; 4 T  (DCX does not set flags)
            JNZ D100_LOOP       ; 10 T
            RET

DELAY_1S:   MVI B, 0AH          ; 10 x 100 ms
D1_LOOP:    CALL DELAY_100MS
            DCR B
            JNZ D1_LOOP
            RET

DELAY_5S:   MVI C, 05H          ; 5 x 1 s
D5_LOOP:    CALL DELAY_1S
            DCR C
            JNZ D5_LOOP
            RET

; ------------------------------------------------------------
; Authorised cards: 12 ASCII characters each.
; These two IDs are examples. Replace them with the IDs of
; your own cards (scan a card and read BUFFER to find its ID).
; ------------------------------------------------------------
CARD_TABLE: DB 31H, 32H, 30H, 30H, 34H, 41H, 35H, 42H, 33H, 43H, 36H, 44H   ; "12004A5B3C6D"
            DB 35H, 33H, 30H, 30H, 41H, 42H, 31H, 32H, 43H, 44H, 39H, 46H   ; "5300AB12CD9F"
