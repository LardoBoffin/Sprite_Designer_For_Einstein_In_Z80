ORG 100h

VDP_DATA:   EQU 08h
VDP_CTRL:   EQU 09h
LINE_LEN:   EQU 64

START:

    CALL SET_VARS

    DI
    CALL INIT_GFX2          ; Set Graphics II and clear screen to dark blue
    CALL DISPLAY_ON        
    CALL INTRO_MENU
    
    LD A, (GRID_SIZE)
    CP 8
    JR Z,INIT_SCREEN	        ;default size so jump past setting grid to 5 (use default 10)
    LD A, 6		                ;set the step size to 6 pixels across		
    LD (STEP_SIZE), A
    LD A,14
    LD (GRID_VALUE_X_POS), A    ;set grid value pos to 14 (default is 10)
    LD A,96
    LD (LINE_LENGTH),A          ;set line length to 128 (default is 64)
    LD A, (SPRITE_X)            ;change start X
    SUB 1
    LD (SPRITE_X), A
    LD A, (SPRITE_Y)            ;change start Y
    SUB 1
    LD (SPRITE_Y), A

INIT_SCREEN:    
    DI
    CALL INIT_GFX2          ; Set Graphics II and clear screen to dark blue
    CALL DISPLAY_ON   
    CALL DRAW_GRID     
    CALL DRAW_MENU    
    CALL CHECK_QUADRANT
    CALL PRINT_GRID_VALUES      
    CALL DRAW_SPRITE 
    CALL UPDATE_GRID_LOOP
    JP START

HALT_LOOP:
	JR HALT_LOOP            ; Hold screen in Assembly Lab

SET_VARS:
    LD A,1
    LD (GRID_X),A
    LD (GRID_Y),A
    LD A,8
    LD (STEP_SIZE),A
    LD (GRID_SIZE),A
    LD A, 64
    LD (LINE_LENGTH),A
    LD A, 10
    LD (GRID_VALUE_X_POS), A
    LD (SPRITE_X), A    
    LD A, 22
    LD (SPRITE_Y), A

    ;clear the ROWS to 0
    LD HL, ROWS         ; Point HL to the start of ROWS
    LD DE, ROWS+1       ; Point DE to the second byte
    LD BC, 31           ; 32 bytes
    LD (HL), 0          ; Set the byte to 0
    LDIR                ; Copy (HL) -> (DE), incrementing both, until BC = 0

    RET
;---------------------------------------------------------
; Shows the current XY coordinates of the sprite in the top left corner of the screen
; debug only
;---------------------------------------------------------

SHOW_XY:
    RET     ;debug only - comment out to show XY coordinates on screen
    PUSH BC
    LD C, 20			;y
    LD A, (GRID_X)
    LD B, 10			;x
    CALL PRINT_NUM8         	; Prints number e.g. 10
    LD C, 20 			;y
    LD A, (GRID_Y)
    LD B, 14			;x
    CALL PRINT_NUM8         	; Prints number e.g. 10
    POP BC
    RET
;---------------------------------------------------------
; B = X0, C = Y0
; D = X1, E = Y1
; draw the 8 by 8 grid       
;---------------------------------------------------------
DRAW_GRID:
    LD A, (START_X)
    LD B, A                 ; Starting X coordinate = 20
    LD A, (GRID_SIZE)	    ; get grid size
    INC A		            ; increase grid size by 1 to create boxes
    LD L, A		            ; Draw 9 vertical lines

V_LINE_LOOP:
    PUSH HL                 ; Save loop counter (L)
    PUSH BC                 ; Save current X coordinate (B)

    LD HL, START_Y          ; calculate Y0 and Y1 based on grid size    
    LD A, (HL)
    LD C, A                 ; Y0 = 23
    LD HL, LINE_LENGTH      ; get the line length
    ADD A, (HL)             ; add it to the START_Y to get Y1
    LD E, A                 ; Set Y1 = Y0 + LINE_LENGTH

    LD D, B                 ; X1 = X0 so vertical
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
     
    LD HL, START_Y          ; calculate Y0 and Y1 based on grid size    
    LD A, (HL)
    LD C, A                 ; Y0 = 23 
    LD A, (GRID_SIZE)	    ; get grid size
    INC A		            ; increase grid size by 1 to create boxes
    LD L, A		            ; Draw 9 vertical lines   
    
H_LINE_LOOP:    
    PUSH HL                 ; Save loop counter (L)
    PUSH BC                 ; Save current X coordinate (B)

    LD HL, START_X          ; calculate X0 and X1 based on grid size
    LD A, (HL)
    LD B,A                  ; set x0 to START_X
    LD HL, LINE_LENGTH      ; get the line length
    ADD A, (HL)             ; add it to the START_X to get X1
    LD D, A                 ; set X1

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
; INTRO_MENU: Display the title and menu options
; ============================================================================
INTRO_MENU:
    LD HL, TITLE1
    LD B, 2                 ; Column 18 (X = 144, right-hand side)
    LD C, 0                 ; Row 
    CALL PRINT_STR    

    LD HL, MENU1_MSG
    LD B, 2                 ; Column 
    LD C, 3                 ; Row 
    CALL PRINT_STR  

    LD HL, MENU2_MSG
    LD B, 2                 ; Column 
    LD C, 5                ; Row 
    CALL PRINT_STR  

    LD HL, MENU3_MSG
    LD B, 2                 ; Column 
    LD C, 7                ; Row 
    CALL PRINT_STR      

    CALL POLL_MAIN_MENU

    RET

; ============================================================================
; DRAW_TEXT: Print 'WASD' at (Col 18, Row 3) etc
; ============================================================================
DRAW_MENU:
    LD HL, TITLE1
    LD B, 2                 ; Column 
    LD C, 0                 ; Row 
    CALL PRINT_STR    

    LD HL, MSG_LINE1        ; Null-terminated string "WASD"
    LD B, 18                ; Column 
    LD C, 3                 ; Row 
    CALL PRINT_STR

    LD HL, MSG_LINE2        ; Null-terminated string "P to paint"
    LD B, 18                ; Column 
    LD C, 5                 ; Row 
    CALL PRINT_STR
    
    LD HL, MSG_LINE3        ; Null-terminated string "T to toggle"
    LD B, 18                ; Column 
    LD C, 7                 ; Row 
    CALL PRINT_STR    

    LD HL, MSG_LINE4        ; Null-terminated string "C to clear"
    LD B, 18                ; Column 
    LD C, 9                 ; Row 9 
    CALL PRINT_STR  

    LD HL, MSG_LINE5        ; Null-terminated string "B back"
    LD B, 18                ; Column 
    LD C, 11                ; Row 11 
    CALL PRINT_STR     

    RET
    
; ============================================================================
; Draw values (0 to 255) of grid going down the screen
; ============================================================================
PRINT_GRID_VALUES:
    LD C, 3                     ; default y
    LD A, (GRID_SIZE)
    CP 8    
    JR Z, COLUMNS8_INIT         ; If 8x8 mode, skip quadrant header & offset
    
    ;16 columns.Print header Q plus quad number 1 to 4
    LD HL, MSG_QUADRANT
    LD B, 14                    ; Column 14
    LD C, 3                     ; Row 3
    CALL PRINT_STR 
    LD A, (QUAD_VALUE)
    PUSH BC
    PUSH HL
    CALL PRINT_DIGIT            ; Prints quadrant number 1 to 4
    POP HL
    POP BC   
    LD C, 4                     ; Start printing row values at Y = 4

    ; Calculate quadrant offset: (QUAD_VALUE - 1) * 8
    LD A, (QUAD_VALUE)
    DEC A                       ; Convert 1-4 to 0-3
    ADD A, A                    ; * 2
    ADD A, A                    ; * 4
    ADD A, A                    ; * 8 (0, 8, 16, or 24)
    JR SET_ROW_ADDR

COLUMNS8_INIT:
    XOR A                       ; Offset = 0 for 8x8 grid

SET_ROW_ADDR:
    LD E, A
    LD D, 0
    LD HL, ROWS
    ADD HL, DE                  ; HL = start of the active quadrant's 8 rows

    LD A, (GRID_VALUE_X_POS)
    LD B, A                     ; Set X column position
    LD A, 8

GRID_VALUE_LOOP:
    LD (ROW_COUNT), A
    LD A, (HL)
    PUSH BC
    PUSH HL
    CALL PRINT_NUM8             ; Prints number e.g. 10
    POP HL
    POP BC
    INC C                       ; Move down a screen row
    INC HL                      ; Advance to next byte in ROWS
    LD A, (ROW_COUNT)     	
    DEC A
    JR NZ, GRID_VALUE_LOOP
    LD A, 1
    LD B,150
    LD C,50
    LD E,15
    LD HL, ROWS
    CALL DRAW_PREVIEW_SPRITE
    RET

; ---------------------------------------------------------
; DELAY_5_FRAMES
; Waits for 25 interrupts (0.5s on 50 Hz PAL Einstein)
; Requires interrupts to be enabled (EI)
; ---------------------------------------------------------
SHORT_DELAY:
    PUSH    AF
    PUSH    BC
    PUSH    DE

    LD      B, 8           ; Outer loop: 5 iterations (5 * 20ms = 100ms)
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
INCLUDE "graphics\spriteCode.asm"
INCLUDE "definitions.asm"    
INCLUDE "fonts.asm"
INCLUDE "keyboard.asm"
INCLUDE "menu.asm"
