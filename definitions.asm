; file1.asm: bring it into main.asm with  include "file1.asm"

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
