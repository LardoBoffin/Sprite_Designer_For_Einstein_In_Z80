POLL_MAIN_MENU:
    RST 8               ; Call MOS MCAL handler
    DEFB 181            ; MCAL 181 ($B5): non-blocking keyboard scan
    ;OR A                ; Check if A == 0 (no key pressed)
    ;RET Z               ; Return if nothing pressed

    CP '1'              ; Did the user press '1'? (31h / 49)
    JP Z, KEY_1_ACTION

    CP '2'              ; Did the user press '2'? (32h / 50)
    JP Z, KEY_2_ACTION

    JP POLL_MAIN_MENU    ; Loop until a valid key is pressed

KEY_1_ACTION:
    LD A, 8             ; Set GRID_SIZE to 8
    LD (GRID_SIZE),A
    RET

KEY_2_ACTION:
    LD A, 16            ; Set GRID_SIZE to 16
    LD (GRID_SIZE),A
    RET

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
    CALL NZ, SET_CELL

    ; 2. T (Bit 5): Tap toggles current cell ON/OFF (XOR)
    BIT 5,C
    CALL NZ, TOGGLE_CELL

    ; 3. C (Bit 6): Tap clears current cell OFF (AND)
    BIT 6,C
    CALL NZ, CLEAR_CELL

    BIT 7,C             ; B = Bit 7 = B (Break) key
    RET NZ

    ; 4. WASD (Bits 0-3): Hold for continuous movement
    BIT 0,B
    CALL NZ,MOVE_UP     ; W
    BIT 1,B
    CALL NZ,MOVE_LEFT   ; A
    BIT 2,B
    CALL NZ,MOVE_DOWN   ; S
    BIT 3,B
    CALL NZ,MOVE_RIGHT  ; D

    CALL CHECK_QUADRANT
    CALL PRINT_GRID_VALUES

    JP UPDATE_GRID_LOOP

; ---------------------------------------------------------
; Safe Movement Routines (Preserving BC across calls)
; ---------------------------------------------------------

MOVE_UP:
    CALL CHECK_QUADRANT
    LD A,(GRID_Y)
    CP 1                ;if already at top row, do nothing
    RET Z
    SUB 1
    LD (GRID_Y),A       ; store current value in grid_y

    PUSH BC             ; Protect B (held keys) and C (new keys)

    LD A, (STEP_SIZE)   ; get the step size
    LD B, A
    LD A, (SPRITE_Y)
    SUB B
    LD (SPRITE_Y), A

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
    CALL SHOW_XY
    RET

MOVE_LEFT:
    CALL CHECK_QUADRANT
    LD A,(GRID_X)
    CP 1
    RET Z
    SUB 1
    LD (GRID_X),A

    PUSH BC

    LD A, (STEP_SIZE)   ; get the step size
    LD B, A
    LD A, (SPRITE_X)
    SUB B
    LD (SPRITE_X), A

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
    CALL SHOW_XY
    RET

MOVE_DOWN:
    CALL CHECK_QUADRANT
    LD A,(GRID_SIZE)
    LD H,A
    LD A,(GRID_Y)
    CP H
    ;CP 8
    RET Z
    ADD A,1
    LD (GRID_Y),A
  
    PUSH BC
    LD A, (STEP_SIZE)   ; get the step size
    LD B, A
    LD A, (SPRITE_Y)
    ADD A, B
    LD (SPRITE_Y), A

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
    CALL SHOW_XY
    RET

MOVE_RIGHT:
    CALL CHECK_QUADRANT
    LD A,(GRID_SIZE)
    LD H,A
    LD A,(GRID_X)
    CP H
    RET Z
    ADD A,1
    LD (GRID_X),A
    
    PUSH BC

    ;LD A,(SPRITE_X)
    ;ADD A,8
    ;LD (SPRITE_X),A

    LD A, (STEP_SIZE)   ; get the step size
    LD B, A
    LD A, (SPRITE_X)
    ADD A, B
    LD (SPRITE_X), A

    CALL DRAW_SPRITE
    POP BC

    BIT 4,B             ; Is P currently held down?
    CALL NZ, SET_CELL    ; Yes -> force new cell ON (OR)

    BIT 5,B             ; Is T currently held down?
    CALL NZ, TOGGLE_CELL ; Yes -> toggle new cell ON/OFF (XOR)

    BIT 6,B             ; Is C currently held down?
    CALL NZ, CLEAR_CELL  ; Yes -> clear new cell OFF (AND)   

    PUSH BC
    CALL SHORT_DELAY
    POP BC
    CALL SHOW_XY
    RET

CHECK_QUADRANT:
    LD A,(GRID_X)
    CP 9                ; Sets Carry if X <= 8 (0-8)
    JR C,QUAD_1_3       ; Jump if X <= 8 (Left side: Quad 1 or 3)

    ; --- X > 8 (Right side: Quad 2 or 4) ---
    LD A,(GRID_Y)
    CP 9                ; Sets Carry if Y <= 8 (0-8)
    JR C,QUAD_2         ; If X > 8 and Y <= 8 -> Quadrant 2

    ; X > 8 and Y > 8 -> Quadrant 4
    LD A,4
    LD (QUAD_VALUE),A   
    RET

QUAD_2:
    LD A,3
    LD (QUAD_VALUE),A   
    RET

    ; --- X <= 8 (Left side: Quad 1 or 3) ---
QUAD_1_3:
    LD A,(GRID_Y)   
    CP 9                ; Sets Carry if Y < 8 (0-7)
    JR C,QUAD_1         ; If X < 8 (or <=8) and Y < 8 -> Quadrant 1

    ; X <= 8 and Y >= 8 -> Quadrant 3
    LD A,2
    LD (QUAD_VALUE),A
    RET

QUAD_1:
    LD A,1
    LD (QUAD_VALUE),A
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
    CALL PRINT_GRID_VALUES
    LD A, (GRID_SIZE)
    CP 8
    JR NZ, FILL16
    CALL FILL_CELL_8
    JP SET_CELL_SKIP
    FILL16:
    CALL FILL_CELL_16          ; Safe to XOR screen now because we know it was 0!

SET_CELL_SKIP:
    POP BC
    ;CALL SHORT_DELAY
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
    CALL PRINT_GRID_VALUES
    LD A, (GRID_SIZE)
    CP 8
    JR NZ, CLEAR16
    CALL FILL_CELL_8
    JP CLEAR_CELL_SKIP
    CLEAR16:
    CALL FILL_CELL_16          ; Safe to XOR screen now because we know it was 0!

CLEAR_CELL_SKIP:
    POP BC
   ; CALL SHORT_DELAY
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
    CALL PRINT_GRID_VALUES
    LD A, (GRID_SIZE)
    CP 8
    JR NZ, TOGGLE16
    CALL FILL_CELL_8
    POP BC
    RET
    TOGGLE16:
    CALL FILL_CELL_16          ; Safe to XOR screen now because we know it was 0!
    POP BC
    ;CALL SHORT_DELAY
    RET

; ---------------------------------------------------------
; Helper: Calculates row address in HL and bitmask in A
; Assumes QUAD_VALUE (1-4) is already set, and GRID_X/Y are 1-16
; ---------------------------------------------------------
GET_CELL_ADDR_MASK:
    CALL CHECK_QUADRANT
    ; 1. Calculate Quadrant Base Offset: (QUAD_VALUE - 1) * 8
    LD A,(QUAD_VALUE)
    DEC A               ; Convert 1-4 to 0-3
    ADD A,A             ; * 2
    ADD A,A             ; * 4
    ADD A,A             ; * 8 (Offset is now 0, 8, 16, or 24)
    LD E,A
    LD D,0
    LD HL,ROWS
    ADD HL,DE           ; HL = base address of current quadrant's 8 rows

    ; 2. Add Local Y Row Offset (0-7)
    LD A,(GRID_Y)
    CP 9                ; Is Y > 8 (Quadrant 3 or 4)?
    JR C,Y_LOCAL        ; If Y <= 8, it's already 1-8
    SUB 8               ; Convert 9-16 to 1-8
Y_LOCAL:
    DEC A               ; Convert 1-8 to 0-7
    LD E,A
    ADD HL,DE           ; HL = exact address of current row (D is still 0)

    ; 3. Calculate Local X Bitmask (1-8)
    LD A,(GRID_X)
    CP 9                ; Is X > 8 (Quadrant 2 or 4)?
    JR C,X_LOCAL        ; If X <= 8, it's already 1-8
    SUB 8               ; Convert 9-16 to 1-8
X_LOCAL:
    LD B,A              ; Loop counter (1-8)
    LD A,%00000001      ; Initial mask (rotates into bit 7 on B=1, bit 0 on B=8)
MASK_LOOP:
    RRCA                
    DJNZ MASK_LOOP
    RET

