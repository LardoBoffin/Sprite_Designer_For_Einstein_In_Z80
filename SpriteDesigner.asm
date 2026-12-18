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
	;LD A, 0
	;LD (P_PRESSED), A
 	CALL    POLL_WASD
 	
        ;LD      B,A             ; B = current key state
        ;LD      A,(KEY_PREVIOUS)
        ;CPL                     ; Invert previous state
        ;AND     B               ; Find newly pressed keys
        LD      C,A             ; C = newly pressed keys
        LD      A,B
       ; LD      (KEY_PREVIOUS),A ; Remember current state   
        
        BIT     4,C
        CALL      NZ,SET_P_PRESSED    ;P will eventually switch on/off a cell        
            
        BIT     0,C
        CALL      NZ,MOVE_UP       ; W
        BIT     1,C
        CALL      NZ,MOVE_LEFT     ; A
        BIT     2,C
        CALL      NZ,MOVE_DOWN     ; S
        BIT     3,C
        CALL      NZ,MOVE_RIGHT    ; D    
    
        JP POLL_MAIN_MENU

SET_P_PRESSED:
	;if P is pressed then flip the current cell before moving
	
	PUSH BC		;the rest of the poll keyboard routine relies on C so save it
	LD HL, ROWS	;get the address of rows area
	LD A, (GRID_Y)	;get the current position of Y so the row / byte to get
	SUB 1		;rows will be zero bound so 1 = 0, 7 = 8 etc.
	LD E, A  
	LD D, 0
	ADD HL, DE	;add the current row to HL to get the row to update	
	
	;get the position in the grid X to get the correct bit
 	LD A, (GRID_X)
 	
 	;check for 1
 	CP 1
 	JR NZ, CHECK_TWO
 	LD A, (HL)	;get the byte to update in A
 	XOR %00000001       ; Sets bit 0 of register A
 	JP SET_P_DONE
 	
 	CHECK_TWO:
 	CP 2
 	JR NZ, CHECK_THREE 	
 	LD A, (HL)	;get the byte to update in A
 	XOR %00000010       ; Sets bit 1 of register A
 	JP SET_P_DONE
 		
	CHECK_THREE: 	
 	CP 3
 	JR NZ, CHECK_FOUR 	
 	LD A, (HL)	;get the byte to update in A
 	XOR %00000100       ; Sets bit 2 of register A
 	JP SET_P_DONE	
	
	CHECK_FOUR:	
 	CP 4
 	JR NZ, CHECK_FIVE	
 	LD A, (HL)	;get the byte to update in A
 	XOR %00001000       ; Sets bit 3 of register A
 	JP SET_P_DONE
 	
 	CHECK_FIVE:
 	CP 5
 	JR NZ, CHECK_SIX	
 	LD A, (HL)	;get the byte to update in A
 	XOR %00010000       ; Sets bit 4 of register A
 	JP SET_P_DONE
 	 
 	CHECK_SIX:
 	CP 6
 	JR NZ, CHECK_SEVEN	
 	LD A, (HL)	;get the byte to update in A
 	XOR %00100000       ; Sets bit 5 of register A
 	JP SET_P_DONE
 	 	
 	CHECK_SEVEN:
  	CP 7
 	JR NZ, CHECK_EIGHT
 	LD A, (HL)	;get the byte to update in A
 	XOR %01000000       ; Sets bit 6 of register A
 	JP SET_P_DONE
 	
 	CHECK_EIGHT:
 	;it must be bit 8 so no check required
  	LD A, (HL)	;get the byte to update in A
 	XOR %10000000       ; Sets bit 7 of register A
 		
 	SET_P_DONE:
 	LD (HL), A	;store the updated value
 	CALL DRAW_GRID_VALUES 
  	CALL FILL_CELL	
 	POP BC
 	
 	
 	CALL SHORT_DELAY
 	RET
 	
MOVE_UP:	
	LD A, (GRID_Y)	
	CP 1
	RET Z
	SUB 1	
	LD (GRID_Y), A	
	LD A, (SPRITE_Y)
	SUB 8
	LD (SPRITE_Y), A 
	CALL DRAW_SPRITE
	CALL SHORT_DELAY
	RET
	
MOVE_LEFT:
	LD A, (GRID_X)
	CP 1
	RET Z
	SUB 1
	LD (GRID_X), A	
	LD A,(SPRITE_X)
	SUB 8
	LD (SPRITE_X),A
	CALL DRAW_SPRITE
	CALL SHORT_DELAY
	RET
	
MOVE_DOWN:
	LD A, (GRID_Y)
	CP 8
	RET Z
	ADD 1
	LD (GRID_Y), A
	LD A, (SPRITE_Y)
	ADD 8
	LD (SPRITE_Y),A 
	CALL DRAW_SPRITE
	CALL SHORT_DELAY
	RET
	
MOVE_RIGHT:
	LD A, (GRID_X)
	CP 8
	RET Z
	ADD 1
	LD (GRID_X), A		
	LD A,(SPRITE_X)
	ADD 8
	LD (SPRITE_X),A
	CALL DRAW_SPRITE
	CALL SHORT_DELAY
	;CALL SHOW_XY	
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

    LD HL, MSG_LINE2        ; Null-terminated string "to move"
    LD B, 18                ; Column 18 (X = 144)
    LD C, 5                 ; Row 6 (6 character rows down)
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

        LD      B, 10           ; Outer loop: 25 iterations (25 * 20ms = 500ms)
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
