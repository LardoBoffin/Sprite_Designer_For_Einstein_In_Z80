UPDATE_GRID_LOOP:
    CALL POLL_WASD
    LD B,A              ; B = ALL currently held keys
    LD A,(KEY_PREVIOUS)
    CPL
    AND B
    LD C,A              ; C = ONLY newly pressed keys
    LD A,B
    LD (KEY_PREVIOUS),A

    ; 1. P (Bit 4): Tap sets current cell ON (OR)
    BIT 4,C
    CALL NZ,SET_CELL

    ; 2. T (Bit 5): Tap toggles current cell ON/OFF (XOR)
    BIT 5,C
    CALL NZ,TOGGLE_CELL

    ; 3. C (Bit 6): Tap clears current cell OFF (AND)
    BIT 6,C
    CALL NZ,CLEAR_CELL

    ; 4. WASD (Bits 0-3): Hold for continuous movement
    BIT 0,B
    CALL NZ,MOVE_UP     ; W
    BIT 1,B
    CALL NZ,MOVE_LEFT   ; A
    BIT 2,B
    CALL NZ,MOVE_DOWN   ; S
    BIT 3,B
    CALL NZ,MOVE_RIGHT  ; D

    JP UPDATE_GRID_LOOP


; ---------------------------------------------------------
; Safe Movement Routines (Preserving BC across calls)
; ---------------------------------------------------------

MOVE_UP:
    LD A,(GRID_Y)
    CP 1
    RET Z
    SUB 1
    LD (GRID_Y),A
    LD A,(SPRITE_Y)
    SUB 8
    LD (SPRITE_Y),A

    PUSH BC             ; Protect B (held keys) and C (new keys)
    CALL DRAW_SPRITE
    POP BC

    BIT 4,B             ; Is P currently held down?
    CALL NZ,SET_CELL    ; Yes -> force new cell ON (OR)

    BIT 5,B             ; Is T currently held down?
    CALL NZ,TOGGLE_CELL ; Yes -> toggle new cell ON/OFF (XOR)

    BIT 6,B             ; Is C currently held down?
    CALL NZ,CLEAR_CELL  ; Yes -> clear new cell OFF (AND)

    PUSH BC
    CALL SHORT_DELAY
    POP BC
    RET

MOVE_LEFT:
    LD A,(GRID_X)
    CP 1
    RET Z
    SUB 1
    LD (GRID_X),A
    LD A,(SPRITE_X)
    SUB 8
    LD (SPRITE_X),A

    PUSH BC
    CALL DRAW_SPRITE
    POP BC

    BIT 4,B             ; Is P currently held down?
    CALL NZ,SET_CELL    ; Yes -> force new cell ON (OR)

    BIT 5,B             ; Is T currently held down?
    CALL NZ,TOGGLE_CELL ; Yes -> toggle new cell ON/OFF (XOR)

    BIT 6,B             ; Is C currently held down?
    CALL NZ,CLEAR_CELL  ; Yes -> clear new cell OFF (AND)    

    PUSH BC
    CALL SHORT_DELAY
    POP BC
    RET

MOVE_DOWN:
    LD A,(GRID_Y)
    CP 8
    RET Z
    ADD A,1
    LD (GRID_Y),A
    LD A,(SPRITE_Y)
    ADD A,8
    LD (SPRITE_Y),A

    PUSH BC
    CALL DRAW_SPRITE
    POP BC

    BIT 4,B             ; Is P currently held down?
    CALL NZ,SET_CELL    ; Yes -> force new cell ON (OR)

    BIT 5,B             ; Is T currently held down?
    CALL NZ,TOGGLE_CELL ; Yes -> toggle new cell ON/OFF (XOR)

    BIT 6,B             ; Is C currently held down?
    CALL NZ,CLEAR_CELL  ; Yes -> clear new cell OFF (AND)   

    PUSH BC
    CALL SHORT_DELAY
    POP BC
    RET

MOVE_RIGHT:
    LD A,(GRID_X)
    CP 8
    RET Z
    ADD A,1
    LD (GRID_X),A
    LD A,(SPRITE_X)
    ADD A,8
    LD (SPRITE_X),A

    PUSH BC
    CALL DRAW_SPRITE
    POP BC

    BIT 4,B             ; Is P currently held down?
    CALL NZ,SET_CELL    ; Yes -> force new cell ON (OR)

    BIT 5,B             ; Is T currently held down?
    CALL NZ,TOGGLE_CELL ; Yes -> toggle new cell ON/OFF (XOR)

    BIT 6,B             ; Is C currently held down?
    CALL NZ,CLEAR_CELL  ; Yes -> clear new cell OFF (AND)   

    PUSH BC
    CALL SHORT_DELAY
    POP BC
    RET

; ---------------------------------------------------------
; SET_CELL: Forces the current cell ON (1) using OR
; ---------------------------------------------------------
SET_CELL:
    PUSH BC
    CALL GET_CELL_ADDR_MASK ; Returns HL = row address, A = bitmask
    LD B,A                  ; Save bitmask in B
    LD A,(HL)               ; A = original row byte
    LD C,A                  ; Save original row byte in C
    OR B                    ; Force target bit to 1
    CP C                    ; Did the byte actually change?
    JR Z,SET_CELL_SKIP      ; No (bit was already 1) -> skip redrawing!

    LD (HL),A               ; Yes -> save updated byte
    CALL DRAW_GRID_VALUES
    CALL FILL_CELL          ; Safe to XOR screen now because we know it was 0!

SET_CELL_SKIP:
    POP BC
    CALL SHORT_DELAY
    RET

CLEAR_CELL:
    PUSH BC
    CALL GET_CELL_ADDR_MASK ; Returns HL = row address, A = bitmask (e.g. 00010000)
    CPL                     ; Invert bitmask so target bit is 0, others 1 (11101111)
    LD B,A                  ; Save inverted bitmask in B
    LD A,(HL)               ; A = original row byte
    LD C,A                  ; Save original row byte in C
    AND B                   ; Force target bit to 0
    CP C                    ; Did the byte actually change?
    JR Z,CLEAR_CELL_SKIP    ; No (bit was already 0) -> skip redrawing!

    LD (HL),A               ; Yes -> save updated byte
    CALL DRAW_GRID_VALUES
    CALL FILL_CELL          ; Safe to XOR screen now because we know it was 1!

CLEAR_CELL_SKIP:
    POP BC
    CALL SHORT_DELAY
    RET

; ---------------------------------------------------------
; TOGGLE_CELL: Flips the current cell (0<->1) using XOR
; ---------------------------------------------------------
TOGGLE_CELL:
    PUSH BC
    CALL GET_CELL_ADDR_MASK ; Returns HL = row address, A = bitmask
    XOR (HL)                ; Flip target bit
    LD (HL),A
    ; Falls straight through into UPDATE_CELL_DISPLAY

UPDATE_CELL_DISPLAY:
    CALL DRAW_GRID_VALUES
    CALL FILL_CELL
    POP BC
    CALL SHORT_DELAY
    RET

; ---------------------------------------------------------
; Helper: Calculates row address in HL and bitmask in A
; ---------------------------------------------------------
GET_CELL_ADDR_MASK:
    LD HL,ROWS
    LD A,(GRID_Y)
    SUB 1               ; Convert 1-8 to 0-7
    LD E,A
    LD D,0
    ADD HL,DE           ; HL = address of current row

    LD A,(GRID_X)
    LD B,A              ; Loop counter (1-8)
    LD A,%10000000      ; Initial mask
MASK_LOOP:
    RLCA                ; Shifts bit into position 0..7
    DJNZ MASK_LOOP
    RET
