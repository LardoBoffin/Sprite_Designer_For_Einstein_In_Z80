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

 	CALL    POLL_WASD
        LD      B,A             ; B = current key state
        LD      A,(KEY_PREVIOUS)
        CPL                     ; Invert previous state
        AND     B               ; Find newly pressed keys
        LD      C,A             ; C = newly pressed keys
        LD      A,B
        LD      (KEY_PREVIOUS),A ; Remember current state   
        
        BIT     4,C
        CALL      NZ,MOVE_RIGHT    ;P will eventually switch on/off a cell            
        BIT     0,C
        CALL      NZ,MOVE_UP       ; W
        BIT     1,C
        CALL      NZ,MOVE_LEFT     ; A
        BIT     2,C
        CALL      NZ,MOVE_DOWN     ; S
        BIT     3,C
        CALL      NZ,MOVE_RIGHT    ; D    
    
        JP POLL_MAIN_MENU
    
MOVE_UP:
	LD A, (SPRITE_Y)
	CP 22
	RET Z
	SUB 8
	LD (SPRITE_Y), A 
	CALL DRAW_SPRITE
	LD A, (GRID_Y)
	SUB 1
	LD (GRID_Y), A
	RET
MOVE_LEFT:
	LD A,(SPRITE_X)
	CP 10
	RET Z
	SUB 8
	LD (SPRITE_X),A
	CALL DRAW_SPRITE
	LD A, (GRID_X)
	SUB 1
	LD (GRID_X), A	
	RET
MOVE_DOWN:
	LD A, (SPRITE_Y)
	CP 78
	RET Z
	ADD 8
	LD (SPRITE_Y),A 
	CALL DRAW_SPRITE
	LD A, (GRID_Y)
	ADD 1
	LD (GRID_Y), A
	RET
MOVE_RIGHT:
	LD A,(SPRITE_X)
	CP 66
	RET Z
	ADD 8
	LD (SPRITE_X),A
	CALL DRAW_SPRITE
	LD A, (GRID_X)
	ADD 1
	LD (GRID_X), A	
	CALL SHOW_XY	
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
   
INCLUDE "graphics.asm"
INCLUDE "definitions.asm"    
INCLUDE "fonts.asm"
INCLUDE "keyboard.asm"
