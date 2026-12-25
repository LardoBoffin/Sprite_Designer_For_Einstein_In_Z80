; ============================================================================
; ULTRA-FAST DRAW_LINE (8-bit Bresenham + Byte-Batching + 192-word Y_TABLE)
; Inputs: B = X0 (0..255), C = Y0 (0..191), D = X1 (0..255), E = Y1 (0..191)
; ============================================================================
DRAW_LINE:
    ; --- Normalize so X0 <= X1 (X always steps +1 left-to-right!) ---
    LD A, D
    CP B                ; Compare X1 (D) with X0 (B)
    JR NC, NO_SWAP      ; If X1 >= X0, no swap needed
    LD A, B             ; Swap X0 <-> X1
    LD B, D
    LD D, A
    LD A, C             ; Swap Y0 <-> Y1
    LD C, E
    LD E, A
NO_SWAP:
    LD A, D
    SUB B
    LD D, A             ; D = dx (0..255)

    ; --- Determine Y step (INC C = 0Ch, DEC C = 0Dh) and dy ---
    LD A, E
    SUB C               ; A = Y1 - Y0
    LD H, 0Ch           ; Opcode for INC C
    JR NC, DY_POS
    NEG                 ; A = |Y1 - Y0|
    LD H, 0Dh           ; Opcode for DEC C
DY_POS:
    LD E, A             ; E = dy (0..191)
    LD A, H
    LD (SHALLOW_STEP_Y), A
    LD (STEEP_STEP_Y), A

    ; --- Compare dx (D) and dy (E) ---
    LD A, D
    CP E                ; Compare dx with dy
    JP C, INIT_STEEP    ; Jump to steep loop if dx < dy

; ============================================================================
; SHALLOW LINE (dx >= dy): Batches up to 8 horizontal pixels per VRAM write!
; ============================================================================
INIT_SHALLOW:
    LD A, D
    LD (SHALLOW_DX+1), A ; Patch dx immediate
    LD A, E
    LD (SHALLOW_DY+1), A ; Patch dy immediate

    LD A, D
    INC A
    LD L, A             ; L = pixel count (dx + 1; 0 means 256)
    SRL D               ; D = error = dx / 2

    ; Compute initial single-pixel bitmask in H for (X0 & 7)
    LD A, B
    AND 07h
    INC A               ; 1..8 rotations
    LD H, A
    LD A, 01h
INIT_MASK_LOOP:
    RRCA
    DEC H
    JR NZ, INIT_MASK_LOOP
    LD H, A             ; H = initial bitmask (80h..01h)
    LD E, 00h           ; E = accumulated byte mask (starts empty)

SHALLOW_LOOP:
    LD A, E
    OR H                ; Add current pixel bit into accumulated byte
    LD E, A

    DEC L               ; Finished all pixels?
    JP Z, FLUSH_AND_RET ; Flush final partial byte and exit

    ; Advance X by +1 and rotate bitmask right
    INC B
    RRC H               ; Rotate single-bit mask right (01h wraps to 80h!)
    JR NC, NO_BYTE_BOUNDARY

    ; Crossed 8-pixel boundary: flush accumulated byte E at (B - 1, C)
    DEC B
    CALL FLUSH_BYTE
    INC B

NO_BYTE_BOUNDARY:
    LD A, D             ; Load current error
SHALLOW_DY:
    SUB 00h             ; err -= dy (patched)
    JR NC, SHALLOW_NO_Y

    ; Y is about to step: flush accumulated pixels on old row first
    LD A, E
    OR A
    JR Z, SKIP_Y_FLUSH
    DEC B
    CALL FLUSH_BYTE
    INC B
SKIP_Y_FLUSH:
    LD A, (SHALLOW_DY+1)
    LD E, A             ; Temporarily hold dy in E (E was 0)
    LD A, D
    SUB E               ; A = err - dy
SHALLOW_DX:
    ADD A, 00h          ; A = err - dy + dx (patched)
    LD E, 00h           ; Restore E = 0
SHALLOW_STEP_Y:
    INC C               ; Self-modified to INC C or DEC C

SHALLOW_NO_Y:
    LD D, A             ; Save updated error
    JR SHALLOW_LOOP

FLUSH_AND_RET:
    CALL FLUSH_BYTE
    RET

; ============================================================================
; FLUSH_BYTE: ORs accumulated bitmask E into VRAM at (B, C), then clears E=0
; ============================================================================
FLUSH_BYTE:
    LD A, E
    OR A
    RET Z               ; Nothing to flush if E == 0

    LD A, B             ; Pass X = B
    EXX
    LD D, A             ; D' = X
    EXX
    LD A, C             ; Pass Y = C
    EXX
    LD L, A             ; L' = Y
    EXX
    LD A, E             ; Pass accumulated mask E
    EXX
    LD B, A             ; B' = accumulated mask

    ; Look up 16-bit row base address in HL' using Y_TABLE[Y * 2]
    LD H, 00h
    ADD HL, HL          ; HL' = Y * 2
    LD A, L
    ADD A, Y_TABLE & 0FFh
    LD L, A
    LD A, H
    ADC A, Y_TABLE / 256
    LD H, A             ; HL' = &Y_TABLE[Y]
    LD A, (HL)          ; Low byte = (Y & 07h)
    INC HL
    LD H, (HL)          ; High byte = (Y >> 3)

    ; Combine (X & F8h) into L'
    LD L, A
    LD A, D             ; A = X
    AND 0F8h
    OR L
    LD L, A             ; HL' = complete VRAM address

    ; Read-Modify-Write VRAM
    LD A, L
    OUT (VDP_CTRL), A
    LD A, H
    OUT (VDP_CTRL), A
    NOP
    NOP
    IN A, (VDP_DATA)
    XOR B
    LD E, A

    LD A, L
    OUT (VDP_CTRL), A
    LD A, H
    OR 40h
    OUT (VDP_CTRL), A
    LD A, E
    OUT (VDP_DATA), A

    EXX                 ; Restore main registers
    LD E, 00h           ; Reset accumulated byte mask to 0
    RET

; ============================================================================
; STEEP LINE (dy > dx): Y steps every iteration (1 pixel per row)
; ============================================================================
INIT_STEEP:
    LD A, D
    LD (STEEP_DX+1), A  ; Patch dx immediate
    LD A, E
    LD (STEEP_DY+1), A  ; Patch dy immediate
    LD A, E
    INC A
    LD L, A             ; L = pixel count (dy + 1)
    LD D, E
    SRL D               ; D = error = dy / 2

STEEP_LOOP:
    CALL FAST_PLOT      ; Plot single pixel at (B, C)
    DEC L
    RET Z               ; Done!

STEEP_STEP_Y:
    INC C               ; Self-modified to INC C or DEC C
    LD A, D             ; Load current error
STEEP_DX:
    SUB 00h             ; err -= dx (patched)
    JR NC, STEEP_NO_X
STEEP_DY:
    ADD A, 00h          ; err += dy (patched)
    INC B               ; X always steps +1 because we normalized X0 <= X1
STEEP_NO_X:
    LD D, A             ; Save updated error
    JR STEEP_LOOP

; ============================================================================
; FAST_PLOT: Single-pixel plot for steep lines using Y_TABLE
; ============================================================================
FAST_PLOT:
    LD A, B
    EXX
    LD D, A             ; D' = X
    EXX
    LD A, C
    EXX
    LD L, A             ; L' = Y

    ; Look up 16-bit row base address in HL' using Y_TABLE[Y * 2]
    LD H, 00h
    ADD HL, HL          ; HL' = Y * 2
    LD A, L
    ADD A, Y_TABLE & 0FFh
    LD L, A
    LD A, H
    ADC A, Y_TABLE / 256
    LD H, A             ; HL' = &Y_TABLE[Y]
    LD A, (HL)          ; Low byte = (Y & 07h)
    INC HL
    LD H, (HL)          ; High byte = (Y >> 3)

    ; Combine (X & F8h) into L'
    LD L, A
    LD A, D             ; A = X
    AND 0F8h
    OR L
    LD L, A             ; HL' = complete VRAM address

    ; Calculate single-pixel bitmask in B'
    LD A, D
    AND 07h
    LD B, A
    INC B
    LD A, 01h
MASK_SHIFT:
    RRCA
    DJNZ MASK_SHIFT
    LD B, A             ; B' = bitmask

    ; Read-Modify-Write VRAM
    LD A, L
    OUT (VDP_CTRL), A
    LD A, H
    OUT (VDP_CTRL), A
    NOP
    NOP
    IN A, (VDP_DATA)
    XOR B
    LD E, A

    LD A, L
    OUT (VDP_CTRL), A
    LD A, H
    OR 40h
    OUT (VDP_CTRL), A
    LD A, E
    OUT (VDP_DATA), A

    EXX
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
; PRINT_DIGIT: Converts a single digit in A to decimal ASCII and prints it
; Inputs: A = Number (0..9), B = Column (0..31), C = Row (0..23)
; ============================================================================
PRINT_DIGIT:
    PUSH BC                 ; Save screen coordinates (Col, Row)
    LD HL, NUM_BUFFER       ; Point HL to a 4-byte RAM scratch buffer

    ; --- 1. Extract digit
    LD B, '0'               ; Start ASCII digit at '0' (48)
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
    
   ; ============================================================================
   ; Draw sprites
   ; ============================================================================ 
DRAW_SPRITE:
    DI                      ; Prevent MOS ISR from resetting VDP address latch!

    ; 1. Write 8x8 Pattern 0 to VRAM 3800h
    LD A, 00h
    OUT (VDP_CTRL), A
    LD A, 38h | 40h
    OUT (VDP_CTRL), A

    LD HL, CURSOR_GFX
    LD B, 8
PAT_LOOP:
    LD A, (HL)              ; 7 T-states
    OUT (VDP_DATA), A       ; 11 T-states
    NOP                     ; 4 T-states
    INC HL                  ; 6 T-states
    DJNZ PAT_LOOP           ; 13 T-states -> Total loop = 41 T-states (Safe!)

     ; Write Sprite 0 Attributes to VRAM 1B00h (1Bh + 40h = 5Bh)
    LD A, 00h
    OUT (09h), A
    LD A, 5Bh
    OUT (09h), A

    LD A, (SPRITE_Y)                ; Sprite 0: Y = 90
    OUT (08h), A
    NOP
    NOP
    LD A, (SPRITE_X)               ; Sprite 0: X = 120
    OUT (08h), A
    NOP
    NOP
    LD A, 0                 ; Sprite 0: Pattern 0
    OUT (08h), A
    NOP
    NOP
    LD A, 9                ; Sprite 0: Colour 15 (White)
    OUT (08h), A
    NOP
    NOP

    ; CRITICAL: Put the D0h stop-marker into Sprite 1 (1B04h)!
    LD A, 0D0h              ; Sprite 1: Y = 208 (D0h) -> Hide Sprites 1..31
    OUT (08h), A

    EI                      ; Safe to re-enable interrupts now
    RET

VDP_DELAY:
    NOP                     ; CALL (17) + NOP (4) + RET (10) = 31 T-states
    RET
    
   ; ============================================================================
   ; Draw a cell in the 8 by 8 sprite grid
   ; ============================================================================ 
FILL_CELL_8:
	LD B, 19           	; Starting X coordinate = 20
    LD A, 7	    		; get grid size
    LD L, A		    	; Draw 9 vertical lines    	
    
    ;get X
    LD      A, (GRID_X)     ; get current grid pos and then multiply by 8
    ADD     A, A            ; num * 2
    ADD     A, A            ; num * 4
    ADD     A, A            ; num * 8
    ADD     A, 3            ; T-states: 3 + (num * 8)
    LD B , A
    ;get Y
    LD      A, (GRID_Y)     ; get current grid pos and then multiply by 8
    ADD     A, A            ; num * 2
    ADD     A, A            ; num * 4
    ADD     A, A            ; num * 8
    ADD     A, 16            ; T-states: 16 + (num * 8)  
    LD (CELL_FILL_Y0), A 
    ADD A, 6
    LD (CELL_FILL_Y1), A 

V_CELL_LINE_LOOP:
    PUSH HL                 ; Save loop counter (L)
    PUSH BC                 ; Save current X coordinate (B)
	PUSH DE
    LD D, B                 ; X1 = X0 so vertical
    LD A, (CELL_FILL_Y0)
    LD C, A
    LD A, (CELL_FILL_Y1)
    LD E, A
    ;LD C, 24           	; Y0 = 10
    ;LD E, 30              	; Y1 = 181
    
    ; Inputs: B = X0 (0..255), C = Y0 (0..191), D = X1 (0..255), E = Y1 (0..191)
    CALL DRAW_LINE          ; Draw first 1px vertical line
	POP DE
    POP BC                  ; Restore X coordinate into B
    POP HL                  ; Restore loop counter into L

	INC B
	INC E
	
   	DEC L                   ; Decrement line counter
    JR NZ, V_CELL_LINE_LOOP       
    RET

  ; ============================================================================
   ; Draw a cell in the 16 by 16 sprite grid
   ; ============================================================================ 
FILL_CELL_16:
    LD A, 5	    		; get grid size
    LD L, A		    	; Draw 5 vertical lines    	
    
    ;get X
    LD  A, (GRID_X)     ; get current grid pos and then multiply by 6
    ADD A, A            ; A = n * 2 
    LD C, A             ; C = n * 2 
    ADD A, A            ; A = n * 4 
    ADD A, C            ; A = (n * 4) + (n * 2) = n * 6 
    ADD A, 5            ;  + (num * 8)
    LD B , A

    LD      A, (GRID_Y)     ; get current grid pos
    ADD     A, A            ; num * 2
    LD      C, A            ; save (num * 2) in B
    ADD     A, A            ; num * 4
    ADD     A, C            ; (num * 4) + (num * 2) = num * 6
    ADD     A, 18           ; 16 + (num * 6)

    LD (CELL_FILL_Y0), A 
    ADD A, 4
    LD (CELL_FILL_Y1), A 

V_CELL_LINE_LOOP_16:
    PUSH HL                 ; Save loop counter (L)
    PUSH BC                 ; Save current X coordinate (B)
	PUSH DE
    LD D, B                 ; X1 = X0 so vertical
    LD A, (CELL_FILL_Y0)
    LD C, A
    LD A, (CELL_FILL_Y1)
    LD E, A
    ;LD C, 24           	; Y0 = 10
    ;LD E, 30              	; Y1 = 181
    
    ; Inputs: B = X0 (0..255), C = Y0 (0..191), D = X1 (0..255), E = Y1 (0..191)
    CALL DRAW_LINE          ; Draw first 1px vertical line
	POP DE
    POP BC                  ; Restore X coordinate into B
    POP HL                  ; Restore loop counter into L

	INC B
	INC E
	
   	DEC L                   ; Decrement line counter
    JR NZ, V_CELL_LINE_LOOP_16       
    RET    
    	

