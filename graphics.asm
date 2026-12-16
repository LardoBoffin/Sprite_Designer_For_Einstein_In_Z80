; ============================================================================
; DRAW_LINE: Bresenham's line algorithm for all 8 octants (Fixed)
; Inputs:  B = X0 (0..255), C = Y0 (0..191)
;          D = X1 (0..255), E = Y1 (0..191)
; ============================================================================
DRAW_LINE:
    ; Calculate dx = |X1 - X0| and step_x (+1 or -1)
    LD A, D
    SUB B                   ; A = X1 - X0
    LD H, 1                 ; Assume step_x = +1
    JR NC, DX_POS
    NEG                     ; |X1 - X0|
    LD H, -1                ; step_x = -1
DX_POS:
    LD (LINE_DX), A
    LD A, H
    LD (LINE_SX), A

    ; Calculate dy = |Y1 - Y0| and step_y (+1 or -1)
    LD A, E
    SUB C                   ; A = Y1 - Y0
    LD L, 1                 ; Assume step_y = +1
    JR NC, DY_POS
    NEG                     ; |Y1 - Y0|
    LD L, -1                ; step_y = -1
DY_POS:
    LD (LINE_DY), A
    LD A, L
    LD (LINE_SY), A

    ; Compare dx and dy to choose major axis
    LD A, (LINE_DX)
    LD H, A
    LD A, (LINE_DY)
    CP H                    ; Compare dy (A) with dx (H)
    JR Z, SHALLOW_LINE      ; If dy == dx, use shallow loop
    JR NC, STEEP_LINE       ; If dy > dx, use steep loop

; --- Shallow Line (dx >= dy): X steps every iteration ---
SHALLOW_LINE:
    LD A, (LINE_DY)
    LD L, A
    LD H, 0
    ADD HL, HL              ; HL = 2 * dy
    LD A, (LINE_DX)
    LD E, A
    LD D, 0
    OR A
    SBC HL, DE              ; HL = (2 * dy) - dx

    LD A, (LINE_DX)
    INC A
    LD D, A                 ; D = remaining pixel count (preserve D!)

SHALLOW_LOOP:
    CALL PLOT               ; Plot pixel at (B, C)
    DEC D
    RET Z                   ; Finished all pixels

    BIT 7, H                ; Is err < 0?
    JR NZ, SHALLOW_NO_Y

    ; Step Y and subtract 2 * dx from err (without touching D)
    LD A, (LINE_SY)
    ADD A, C
    LD C, A                 ; Y += step_y

    PUSH BC
    LD A, (LINE_DX)
    LD C, A
    LD B, 0
    OR A
    SBC HL, BC              ; err -= dx
    OR A
    SBC HL, BC              ; err -= dx
    POP BC

SHALLOW_NO_Y:
    ; Step X and add 2 * dy to err (without touching D)
    LD A, (LINE_SX)
    ADD A, B
    LD B, A                 ; X += step_x

    PUSH BC
    LD A, (LINE_DY)
    LD C, A
    LD B, 0
    ADD HL, BC              ; err += dy
    ADD HL, BC              ; err += dy
    POP BC

    JR SHALLOW_LOOP

; --- Steep Line (dy > dx): Y steps every iteration ---
STEEP_LINE:
    LD A, (LINE_DX)
    LD L, A
    LD H, 0
    ADD HL, HL              ; HL = 2 * dx
    LD A, (LINE_DY)
    LD E, A
    LD D, 0
    OR A
    SBC HL, DE              ; HL = (2 * dx) - dy

    LD A, (LINE_DY)
    INC A
    LD D, A                 ; D = remaining pixel count (preserve D!)

STEEP_LOOP:
    CALL PLOT               ; Plot pixel at (B, C)
    DEC D
    RET Z                   ; Finished all pixels

    BIT 7, H                ; Is err < 0?
    JR NZ, STEEP_NO_X

    ; Step X and subtract 2 * dy from err (without touching D)
    LD A, (LINE_SX)
    ADD A, B
    LD B, A                 ; X += step_x

    PUSH BC
    LD A, (LINE_DY)
    LD C, A
    LD B, 0
    OR A
    SBC HL, BC              ; err -= dy
    OR A
    SBC HL, BC              ; err -= dy
    POP BC

STEEP_NO_X:
    ; Step Y and add 2 * dx to err (without touching D)
    LD A, (LINE_SY)
    ADD A, C
    LD C, A                 ; Y += step_y

    PUSH BC
    LD A, (LINE_DX)
    LD C, A
    LD B, 0
    ADD HL, BC              ; err += dx
    ADD HL, BC              ; err += dx
    POP BC

    JR STEEP_LOOP

; ============================================================================
; PLOT: Plot a single pixel at (X = B, Y = C) in Graphics II mode (0000h base)
; Preserves: BC, DE, HL
; ============================================================================
PLOT:
    PUSH BC
    PUSH DE
    PUSH HL

    ; Calculate VRAM address in HL
    LD A, C
    AND 07h
    LD E, A
    LD A, B
    AND 0F8h
    OR E
    LD L, A

    LD A, C
    SRL A
    SRL A
    SRL A
    LD H, A                 ; HL = VRAM address

    ; Read existing byte from VRAM
    LD A, L
    OUT (VDP_CTRL), A
    LD A, H
    OUT (VDP_CTRL), A
    NOP
    NOP
    IN A, (VDP_DATA)
    LD D, A                 ; D = existing byte

    ; Fast bitmask lookup while preserving VRAM address HL
    PUSH HL                 ; Save VRAM address on stack
    LD A, B
    AND 07h
    LD HL, BIT_MASKS
    ADD A, L
    LD L, A
    JR NC, NO_CARRY
    INC H
NO_CARRY:
    LD A, (HL)              ; A = exact pixel bitmask
    POP HL                  ; Restore VRAM address into HL

    OR D                    ; Combine new pixel bit with existing byte
    LD D, A

    ; Write updated byte back to VRAM
    LD A, L
    OUT (VDP_CTRL), A
    LD A, H
    OR 40h
    OUT (VDP_CTRL), A
    LD A, D
    OUT (VDP_DATA), A

    POP HL
    POP DE
    POP BC
    RET

; ============================================================================
; INIT_GFX2: Configure TMS9929A for Graphics II with screen blanked during setup
; ============================================================================
INIT_GFX2:
    ; 1. Load VDP registers with Display OFF (R1 = A0h -> Bit 6 = 0)
    LD HL, VDP_REGS_G2
    LD B, 8
    LD C, 80h
REG_LOOP:
    LD A, (HL)
    OUT (VDP_CTRL), A
    LD A, C
    OUT (VDP_CTRL), A
    INC HL
    INC C
    DJNZ REG_LOOP

    ; 2. Clear Pattern Table (0000h - 17FFh = 1800h bytes) at full speed
    XOR A
    OUT (VDP_CTRL), A
    LD A, 40h
    OUT (VDP_CTRL), A
    LD BC, 1800h
    XOR A
CLEAR_VRAM:
    OUT (VDP_DATA), A
    DEC BC
    LD A, B
    OR C
    LD A, 0
    JR NZ, CLEAR_VRAM

    ; 3. Fill Colour Table (2000h - 37FFh) with White (F) on Dark Blue (4)
    LD A, 00h
    OUT (VDP_CTRL), A
    LD A, 20h | 40h
    OUT (VDP_CTRL), A
    LD BC, 1800h
    LD A, 0F4h
FILL_COLOUR:
    OUT (VDP_DATA), A
    DEC BC
    LD D, A
    LD A, B
    OR C
    LD A, D
    JR NZ, FILL_COLOUR

    ; 4. Fill Name Table (1800h - 1AFFh) with 0..255 x 3
    LD A, 00h
    OUT (VDP_CTRL), A
    LD A, 18h | 40h
    OUT (VDP_CTRL), A
    LD D, 3
THIRD_LOOP:
    LD B, 0
    XOR A
CELL_LOOP:
    OUT (VDP_DATA), A
    INC A
    DJNZ CELL_LOOP
    DEC D
    JR NZ, THIRD_LOOP

    ; 5. Hide all 32 hardware sprites (Y = D0h in Sprite Attribute Table 1B00h)
    LD A, 00h
    OUT (VDP_CTRL), A
    LD A, 1Bh | 40h
    OUT (VDP_CTRL), A
    LD A, 0D0h              ; Y = 208 (D0h) disables sprite processing
    OUT (VDP_DATA), A
    RET



; ============================================================================
; DISPLAY_ON: Enable TMS9929A active display (R1 = E0h -> Bit 6 = 1)
; ============================================================================
DISPLAY_ON:
    LD A, 11100000b         ; E0h: 16K VRAM, Display ON, Interrupts ON
    OUT (VDP_CTRL), A
    LD A, 81h               ; Select Register 1 (80h | 01h)
    OUT (VDP_CTRL), A
    RET



; ============================================================================
; PRINT_STR: Write a null-terminated ASCII string into Graphics II Pattern VRAM
; Inputs: HL = pointer to string, B = Column (0..31), C = Row (0..23)
; ============================================================================
PRINT_STR:
    LD A, (HL)              ; Fetch next ASCII character
    OR A                    ; Is it 0 (end of string)?
    RET Z

    PUSH HL                 ; Save string pointer
    PUSH BC                 ; Save (Col, Row)

    ; Calculate VRAM Pattern address: H = Row, L = Col * 8
    LD A, B
    SLA A                   ; Col * 2
    SLA A                   ; Col * 4
    SLA A                   ; Col * 8
    LD L, A                 ; Low address byte
    LD H, C                 ; High address byte = Row

    ; Set VDP to WRITE at HL (H | 40h)
    LD A, L
    OUT (VDP_CTRL), A
    LD A, H
    OR 40h
    OUT (VDP_CTRL), A

    ; Find 8-byte glyph in FONT_TABLE: offset = (ASCII - 32) * 8
    POP BC                  ; Peek BC
    POP HL                  ; Peek HL
    PUSH HL
    PUSH BC

    LD A, (HL)              ; Reload ASCII character
    SUB 32                  ; Font starts at ASCII 32 (space)
    LD L, A
    LD H, 0
    ADD HL, HL              ; * 2
    ADD HL, HL              ; * 4
    ADD HL, HL              ; * 8
    LD DE, FONT_TABLE
    ADD HL, DE              ; HL = address of 8-byte character bitmap

    ; Copy 8 rows of the character glyph to VRAM
    LD B, 8
    
GLYPH_LOOP:
    LD A, (HL)
    OUT (VDP_DATA), A
    INC HL
    DJNZ GLYPH_LOOP

    POP BC                  ; Restore (Col, Row)
    POP HL                  ; Restore string pointer
    INC HL                  ; Advance to next character
    INC B                   ; Advance to next screen column
    JR PRINT_STR 
       
; ============================================================================
; PRINT_NUM8: Converts an 8-bit number in A to decimal ASCII and prints it
; Inputs: A = Number (0..255), B = Column (0..31), C = Row (0..23)
; ============================================================================
PRINT_NUM8:
    PUSH BC                 ; Save screen coordinates (Col, Row)
    LD HL, NUM_BUFFER       ; Point HL to a 4-byte RAM scratch buffer

    ; --- 1. Extract Hundreds (100s) ---
    LD B, '0'               ; Start ASCII digit at '0' (48)
HUNDREDS_LOOP:
    CP 100                  ; Is A < 100?
    JR C, STORE_HUNDREDS    ; If yes, we are done with hundreds
    SUB 100                 ; Subtract 100
    INC B                   ; Increment ASCII digit ('0' -> '1' -> '2')
    JR HUNDREDS_LOOP
STORE_HUNDREDS:
    LD (HL), B              ; Write hundreds character to buffer
    INC HL                  ; Advance buffer pointer

    ; --- 2. Extract Tens (10s) ---
    LD B, '0'               ; Reset ASCII digit to '0'
TENS_LOOP:
    CP 10                   ; Is A < 10?
    JR C, STORE_TENS        ; If yes, we are done with tens
    SUB 10                  ; Subtract 10
    INC B                   ; Increment ASCII digit
    JR TENS_LOOP
STORE_TENS:
    LD (HL), B              ; Write tens character to buffer
    INC HL                  ; Advance buffer pointer

    ; --- 3. Extract Ones (1s) ---
    ADD A, '0'              ; Whatever remains (0..9) + '0' gives ASCII digit
    LD (HL), A              ; Write ones character to buffer
    INC HL

    ; --- 4. Null-Terminate ---
    LD (HL), 0              ; End string with 0 for PRINT_STR

    ; --- 5. Print the String ---
    POP BC                  ; Restore (Col, Row)
    LD HL, NUM_BUFFER       ; Point HL to the start of our new string
    CALL PRINT_STR          ; Call print string
    RET
