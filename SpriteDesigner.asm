ORG 100h
INCLUDE "fonts.asm"

VDP_DATA:   EQU 08h
VDP_CTRL:   EQU 09h
START_X:    EQU 10
START_Y:    EQU 23
LINE_LEN:   EQU 64

START:
    LD A, 8		    ;set gride size to 8
    LD (GRID_SIZE),A
    CP 8
    JR Z,INIT_SCREEN	    ;default size so jump past setting grid to 5 (use default 10)
    LD A, 5		    ;set the stpe size to 10 pixels across		
    LD (STEP_SIZE),A

INIT_SCREEN:    
    DI
    CALL INIT_GFX2          ; Set Graphics II and clear screen to dark blue
    CALL DRAW_GRID  
    CALL DRAW_MENU
    CALL DRAW_GRID_VALUES
    CALL DISPLAY_ON

HALT_LOOP:
    JR HALT_LOOP            ; Hold screen in Assembly Lab

DRAW_GRID:
    LD B, START_X                ; Starting X coordinate = 20
    LD A, (GRID_SIZE)	    ; get grid size
    INC A		    ; increase grid size by 1 to create boxes
    LD L, A		    ; Draw 9 vertical lines

V_LINE_LOOP:
    PUSH HL                 ; Save loop counter (L)
    PUSH BC                 ; Save current X coordinate (B)

    LD D, B                 ; X1 = X0 so vertical
    LD C, START_Y           ; Y0 = 10
    LD E, LINE_LEN + START_Y              ; Y1 = 181
    CALL DRAW_LINE          ; Draw first 1px vertical line

    POP BC                  ; Restore X coordinate into B
    POP HL                  ; Restore loop counter into L

    LD A, B                 ; Increase X by 10
    PUSH HL
    LD HL, STEP_SIZE        ; Point HL at the memory address
    ADD A, (HL)             ; Add the byte stored at STEP_SIZE to A
    POP HL
    LD B, A

    DEC L                   ; Decrement line counter
    JR NZ, V_LINE_LOOP
 
    ;B = X0, C = Y0
    ;D = X1, E = Y1
     
    LD C, START_Y           ; set Y0    
    LD A, (GRID_SIZE)	    ; get grid size
    INC A		    ; increase grid size by 1 to create boxes
    LD L, A		    ; Draw 9 vertical lines   
    
H_LINE_LOOP:    
    PUSH HL                 ; Save loop counter (L)
    PUSH BC                 ; Save current X coordinate (B)
    
    LD B, START_X                ; Starting X coordinate = 20
    LD D, LINE_LEN + START_X             ; set X1
    LD E, C                 ; make both Ys the same
    CALL DRAW_LINE          ; Draw first 1px horizontalline

    POP BC                  ; Restore X coordinate into B
    POP HL                  ; Restore loop counter into L

    LD A, C                 ; Increase y by 10
    PUSH HL
    LD HL, STEP_SIZE        ; Point HL at the memory address
    ADD A, (HL)             ; Add the byte stored at STEP_SIZE to A
    POP HL
    LD C, A

    DEC L                   ; Decrement line counter
    JR NZ, H_LINE_LOOP
        
    RET
    
; file1.asm: bring it into main.asm with  include "file1.asm"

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
; DRAW_TEXT: Print 'WASD' at (Col 18, Row 4) and 'to move' at (Col 18, Row 6)
; ============================================================================
DRAW_MENU:

    LD HL, TITLE1
    LD B, 0                ; Column 18 (X = 144, right-hand side)
    LD C, 0                 ; Row 4 (4 character rows down)
    CALL PRINT_STR    

    LD HL, MSG_LINE1        ; Null-terminated string "WASD"
    LD B, 18                ; Column 18 (X = 144, right-hand side)
    LD C, 3                 ; Row 4 (4 character rows down)
    CALL PRINT_STR

    LD HL, MSG_LINE2        ; Null-terminated string "to move"
    LD B, 18                ; Column 18 (X = 144)
    LD C, 5                 ; Row 6 (6 character rows down)
    CALL PRINT_STR
    RET
    
; ============================================================================
; Draw values of grid going down the screen
; ============================================================================
DRAW_GRID_VALUES:
     LD L, 8
     LD C, 3 			;y
     
 GRID_VALUE_LOOP:
     LD A, 0
     LD B, 10			;x
     PUSH BC
     PUSH HL
     CALL PRINT_NUM8         	; Prints number e.g. 10
     POP HL
     POP BC
     INC C
     DEC L
     JR NZ,GRID_VALUE_LOOP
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
    
NUM_BUFFER:
    DS 4                    ; 3 digits + 1 null terminator

LINE_VALUE: DB 10    
; Line variables in RAM
LINE_DX:    DB 0
LINE_DY:    DB 0
LINE_SX:    DB 0
LINE_SY:    DB 0
    
TITLE1: DEFB 'Sprite Designer - Lardo Boffin'
DB 0    
MSG_LINE1:  DEFB 'WASD' 
DB 0 				;0 terminated
MSG_LINE2:  DEFB 'to move'   
DB 0   				;0 terminated 
VDP_REGS_G2:
    DB 00000010b            ; R0: Graphics II mode (M3 = 1)
    DB 10100000b            ; R1: 16K VRAM, Display BLANKED (Bit 6 = 0)
    DB 00000110b            ; R2: Name Table = 1800h
    DB 11111111b            ; R3: Colour Table = 2000h
    DB 00000011b            ; R4: Pattern Table = 0000h
    DB 00110110b            ; R5: Sprite Attributes = 1B00h
    DB 00000111b            ; R6: Sprite Patterns = 3800h
    DB 00000100b            ; R7: Border = Dark Blue

    
STEP_SIZE:  DB 8
GRID_SIZE:  DB 8

BIT_MASKS:
    DB 80h, 40h, 20h, 10h, 08h, 04h, 02h, 01h
