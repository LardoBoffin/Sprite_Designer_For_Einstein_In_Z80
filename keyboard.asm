
; TC-01 keyboard polling
;
; Return value in A:
;   Bit 0 = W
;   Bit 1 = A
;   Bit 2 = S
;   Bit 3 = D
;
; A set bit means the key is pressed.

POLL_WASD:

        LD      C,00H        ; Clear result

; --------------------------------
; Scan row 5 (W is bit 5)
; --------------------------------

        LD      A,0EH        ; Select PSG register 14
        OUT     (02H),A

        LD      A,0DFH       ; Select keyboard row 5
        OUT     (03H),A

        LD      A,0FH        ; Select PSG register 15
        OUT     (02H),A

        IN      A,(02H)      ; Read keyboard columns

        BIT     5,A          ; Is W pressed?
        JR      NZ,SCAN_ROW6
        SET     0,C          ; Yes: set result bit 0

; --------------------------------
; Scan row 6 (A, S and D)
; --------------------------------

SCAN_ROW6:

        LD      A,0EH
        OUT     (02H),A

        LD      A,0BFH       ; Select keyboard row 6
        OUT     (03H),A

        LD      A,0FH
        OUT     (02H),A

        IN      A,(02H)

        BIT     6,A          ; Is A pressed?
        JR      NZ,CHECK_S
        SET     1,C

CHECK_S:
        BIT     5,A          ; Is S pressed?
        JR      NZ,CHECK_D
        SET     2,C

CHECK_D:
        BIT     4,A          ; Is D pressed?
        JR      NZ,DONE_WASD
        SET     3,C

DONE_WASD:
        LD      A,C
        RET

