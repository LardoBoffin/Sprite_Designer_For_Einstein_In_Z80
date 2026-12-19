ORG 100h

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
    	LD A, 5		    ;set the step size to 5 pixels across		
    	LD (STEP_SIZE),A

INIT_SCREEN:    
    	DI
    	CALL INIT_GFX2          ; Set Graphics II and clear screen to dark blue
    	CALL DISPLAY_ON
    	CALL DRAW_GRID     
	CALL DRAW_MENU    
    	CALL DRAW_GRID_VALUES      
    	CALL DRAW_SPRITE  
    	CALL POLL_MAIN_MENU

HALT_LOOP:
	JR HALT_LOOP            ; Hold screen in Assembly Lab

POLL_MAIN_MENU:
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

    ; 3. WASD (Bits 0-3): Hold for continuous movement
    BIT 0,B
    CALL NZ,MOVE_UP     ; W
    BIT 1,B
    CALL NZ,MOVE_LEFT   ; A
    BIT 2,B
    CALL NZ,MOVE_DOWN   ; S
    BIT 3,B
    CALL NZ,MOVE_RIGHT  ; D

    JP POLL_MAIN_MENU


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


SHOW_XY:
     LD C, 20			;y
     LD A, (GRID_X)
     LD B, 10			;x
     CALL PRINT_NUM8         	; Prints number e.g. 10
     LD C, 20 			;y
     LD A, (GRID_Y)
     LD B, 14			;x
     CALL PRINT_NUM8         	; Prints number e.g. 10
            
DRAW_GRID:
    LD B, START_X           ; Starting X coordinate = 20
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

    LD HL, MSG_LINE2        ; Null-terminated string "P to paint"
    LD B, 18                ; Column 18 (X = 144)
    LD C, 5                 ; Row 6 (6 character rows down)
    CALL PRINT_STR
    
    LD HL, MSG_LINE3        ; Null-terminated string "T to toggle"
    LD B, 18                ; Column 18 (X = 144)
    LD C, 7                 ; Row 6 (6 character rows down)
    CALL PRINT_STR    
    RET
    
; ============================================================================
; Draw values of grid going down the screen
; ============================================================================
DRAW_GRID_VALUES:
     	LD HL, ROWS	;get the address of rows area
     	LD A, 8
     	LD (ROW_COUNT),A
    	LD C, 3 			;y		
	
GRID_VALUE_LOOP:
	LD (ROW_COUNT),A
     	LD A, (HL)
     	LD B, 10			;x
     	PUSH BC
     	PUSH HL
     	CALL PRINT_NUM8         	; Prints number e.g. 10
     	POP HL
     	POP BC
     	INC C				;move down a row
     	INC HL				;get next row to be displayed
     	LD A, (ROW_COUNT)     	
    	DEC A
     	JR NZ,GRID_VALUE_LOOP
     	RET
; ---------------------------------------------------------
; DELAY_25_FRAMES
; Waits for 25 interrupts (0.5s on 50 Hz PAL Einstein)
; Requires interrupts to be enabled (EI)
; ---------------------------------------------------------
SHORT_DELAY:
        PUSH    AF
        PUSH    BC
        PUSH    DE

        LD      B, 5           ; Outer loop: 25 iterations (25 * 20ms = 500ms)
OUTER_LOOP:
        LD      DE, 3076        ; Inner loop: ~20ms at 4 MHz
INNER_LOOP:
        DEC     DE              ; 6 T-states
        LD      A, D            ; 4 T-states
        OR      E               ; 4 T-states
        JR      NZ, INNER_LOOP  ; 12 T-states (taken) / 7 T-states (not taken)
                                ; Inner loop total = 26 T-states * 3076 = ~79,971 T-states

        DJNZ    OUTER_LOOP      ; 13 T-states (taken) / 8 T-states (not taken)

        POP     DE
        POP     BC
        POP     AF
        RET
          
INCLUDE "graphics.asm"
INCLUDE "definitions.asm"    
INCLUDE "fonts.asm"
INCLUDE "keyboard.asm"
