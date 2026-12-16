TatungBytesAssembly Lab
Back to TatungBytes
Write Z80 Assembly and Run It on an Einstein
Hide This
A Tatung Einstein in your browser, with an editor underneath. Write a program or Open an Example from the courses, then press Run to run it at full speed, or Run in Steps to go through it one instruction at a time and watch the Registers change. Click a line number to stop there. Download DSK takes it to a real Einstein on a Gotek. Nothing to install, and your code stays in your browser.

Machine

Tatung Einstein TC-01

Tatung Einstein 256
Starting the Einstein…


Assembled 1422 bytes and running. Click the screen to type into the Einstein.

Pause
Step Back
Step
1
Step Over
Reset
Registers
Memory
Video
Memory Map
Frame Meter
Numbers
Show Keyboard

Run

Run in Steps
Open an Example
Copy Code
Download .asm
Download DSK
Download MFI
Theme
Modern Dark
main.asm
fonts.asm
×
graphics.asm
×
definitions.asm
×
+ New File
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
Line 1, column 1
Drag the corner to make the editor taller.
Programs are assembled by GNU z80asm 1.8, the assembler the Z80 assembly course uses, and run as a .COM at 0100h, just as the VS Code extension runs them. The column beside the line numbers is the address each line assembles to. main.asm is the program; add files with New File and bring them in with include "name.asm". The disc downloads boot XtalDOS and run your program as MAIN.COM, with your source files on the disc too. Your code stays in this browser; nothing is sent to us.