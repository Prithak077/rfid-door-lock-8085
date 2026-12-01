; ============================================================
;  RFID Door Lock (8085), simulator version
; ------------------------------------------------------------
;  The same card check as lock.asm, without the reader, the
;  8251 or the delays, so it runs in GNUSim8085.
;
;  How to use:
;   1. Load this file in GNUSim8085 and press Assemble, then Execute.
;   2. Look at memory address 2200H (RESULT):
;        01H = card authorised (door would unlock)
;        00H = card rejected
;      Port 00H shows the output pattern: 03H granted, 0CH denied.
;   3. To test a rejected card, change any byte of TEST_CARD
;      and run it again.
; ============================================================

PPI_PA      EQU 00H
PPI_CTRL    EQU 03H

CARD_LEN    EQU 0CH
NUM_CARDS   EQU 02H
BUFFER      EQU 2100H
RESULT      EQU 2200H

OUT_GRANT   EQU 03H
OUT_DENY    EQU 0CH

            ORG 2000H

START:      LXI SP, 27FFH
            MVI A, 80H
            OUT PPI_CTRL
            CALL LOAD_TEST      ; pretend a card was scanned
            CALL CHECK_CARD     ; A = 01H if authorised
            STA RESULT
            CPI 01H
            JZ GRANT
            MVI A, OUT_DENY
            OUT PPI_PA
            HLT
GRANT:      MVI A, OUT_GRANT
            OUT PPI_PA
            HLT

; copy TEST_CARD into BUFFER (instead of reading the RFID reader)
LOAD_TEST:  LXI D, TEST_CARD
            LXI H, BUFFER
            MVI C, CARD_LEN
LT_LOOP:    LDAX D
            MOV M, A
            INX D
            INX H
            DCR C
            JNZ LT_LOOP
            RET

; same routine as in lock.asm
CHECK_CARD: LXI D, CARD_TABLE
            MVI B, NUM_CARDS
CC_NEXT:    LXI H, BUFFER
            MVI C, CARD_LEN
            PUSH D
CC_LOOP:    LDAX D
            CMP M
            JNZ CC_DIFF
            INX D
            INX H
            DCR C
            JNZ CC_LOOP
            POP D
            MVI A, 01H
            RET
CC_DIFF:    POP D
            MOV A, E
            ADI CARD_LEN
            MOV E, A
            MOV A, D
            ACI 00H
            MOV D, A
            DCR B
            JNZ CC_NEXT
            MVI A, 00H
            RET

; the card being "scanned": this is the second authorised card
TEST_CARD:  DB 35H, 33H, 30H, 30H, 41H, 42H, 31H, 32H, 43H, 44H, 39H, 46H   ; "5300AB12CD9F"

CARD_TABLE: DB 31H, 32H, 30H, 30H, 34H, 41H, 35H, 42H, 33H, 43H, 36H, 44H   ; "12004A5B3C6D"
            DB 35H, 33H, 30H, 30H, 41H, 42H, 31H, 32H, 43H, 44H, 39H, 46H   ; "5300AB12CD9F"
