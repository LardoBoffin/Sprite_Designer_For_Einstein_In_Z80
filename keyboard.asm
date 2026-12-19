POLL_WASD:
; Return value in A:
;   Bit 0 = W
;   Bit 1 = A
;   Bit 2 = S
;   Bit 3 = D
;   Bit 4 = P
;   Bit 5 = T

        LD      C,00H        ; Clear result

; --------------------------------
; Scan row 5 (W is bit 5, T is bit 2)
; --------------------------------

        LD      A,0EH
        OUT     (02H),A
        LD      A,0DFH
        OUT     (03H),A
        LD      A,0FH
        OUT     (02H),A
        IN      A,(02H)

        BIT     5,A          ; Check W
        JR      NZ,CHECK_T
        SET     0,C

CHECK_T:
        BIT     2,A          ; Check T (same row!)
        JR      NZ,SCAN_ROW6
        SET     5,C          ; Bit 5 = T

; --------------------------------
; Scan row 6 (A, S and D)
; --------------------------------

SCAN_ROW6:
        LD      A,0EH
        OUT     (02H),A
        LD      A,0BFH
        OUT     (03H),A
        LD      A,0FH
        OUT     (02H),A
        IN      A,(02H)

        BIT     6,A
        JR      NZ,CHECK_S
        SET     1,C

CHECK_S:
        BIT     5,A
        JR      NZ,CHECK_D
        SET     2,C

CHECK_D:
        BIT     4,A
        JR      NZ,SCAN_ROW1
        SET     3,C

; --------------------------------
; Scan row 1 (P is bit 2)
; --------------------------------

SCAN_ROW1:
        LD      A,0EH
        OUT     (02H),A
        LD      A,0FDH
        OUT     (03H),A
        LD      A,0FH
        OUT     (02H),A
        IN      A,(02H)

        BIT     2,A
        JR      NZ,DONE_WASD
        SET     4,C

DONE_WASD:
        LD      A,C
        RET
