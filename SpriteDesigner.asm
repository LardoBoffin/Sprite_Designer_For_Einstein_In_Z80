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
    CALL UPDATE_GRID_LOOP

HALT_LOOP:
	JR HALT_LOOP            ; Hold screen in Assembly Lab

;---------------------------------------------------------
; Shows the current XY coordinates of the sprite in the top left corner of the screen
; debug only
;---------------------------------------------------------

SHOW_XY:
    LD C, 20			;y
    LD A, (GRID_X)
    LD B, 10			;x
    CALL PRINT_NUM8         	; Prints number e.g. 10
    LD C, 20 			;y
    LD A, (GRID_Y)
    LD B, 14			;x
    CALL PRINT_NUM8         	; Prints number e.g. 10

;draw the 8 by 8 grid       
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
    LD B, 2                 ; Column 18 (X = 144, right-hand side)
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

    LD HL, MSG_LINE4        ; Null-terminated string "C to clear"
    LD B, 18                ; Column 18 (X = 144)
    LD C, 9                 ; Row 9 (9 character rows down)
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

    LD      B, 5           ; Outer loop: 5 iterations (5 * 20ms = 100ms)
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
          
INCLUDE "graphics\graphics.asm"
INCLUDE "definitions.asm"    
INCLUDE "fonts.asm"
INCLUDE "keyboard.asm"
INCLUDE "menu.asm"
