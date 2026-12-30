NUM_BUFFER:
    DS 4                    ; 3 digits + 1 null terminator

REPEAT_TIMER:   DB 0    ; Countdown for initial delay vs. fast repeat

LINE_VALUE: DB 10    
; Line variables in RAM
LINE_DX:    DB 0
LINE_DY:    DB 0
LINE_SX:    DB 0
LINE_SY:    DB 0

SPRITE_X:   DB 10
SPRITE_Y:   DB 22

LINE_LENGTH: DB 64
START_Y: DB 23
START_X: DB 10

GRID_VALUE_X_POS: DB 10

GRID_X: DB 1
GRID_Y: DB 1	
P_PRESSED: DB 0
ROW_COUNT: DB 0   

TITLE1: DEFB 'Sprite Designer - L Boffin'
	DB 0    
MSG_LINE1:  DEFB 'WASD to move' 
	DB 0 				;0 terminated
MSG_LINE2:  DEFB 'P to paint'   
	DB 0   				;0 terminated 
MSG_LINE3:  DEFB 'T to toggle'   
	DB 0   				;0 terminated 	
MSG_LINE4:  DEFB 'C to clear'
    DB 0   				;0 terminated
MSG_LINE5:  DEFB 'B back'
    DB 0   				;0 terminated
MSG_QUADRANT: DEFB 'Q-'
    DB 0

MENU1_MSG: DEFB 'Press 1 or 2 for grid size.'
    DB 0
MENU2_MSG: DEFB '1 = 8x8 grid'
    DB 0
MENU3_MSG: DEFB '2 = 16x16 grid'
    DB 0


QUAD_VALUE: DB 1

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

ROWS:   DEFB 0,0,0,0,0,0,0,0
        DEFB 0,0,0,0,0,0,0,0
        DEFB 0,0,0,0,0,0,0,0
        DEFB 0,0,0,0,0,0,0,0

SPRITE_STOP_MARKER: DEFB 0D0h

; ============================================================================
; Y_TABLE: 192 words mapping Y (0..191) -> ((Y >> 3) * 256) + (Y & 7)
; ============================================================================
Y_TABLE:
    DW 0000h,0001h,0002h,0003h,0004h,0005h,0006h,0007h
    DW 0100h,0101h,0102h,0103h,0104h,0105h,0106h,0107h
    DW 0200h,0201h,0202h,0203h,0204h,0205h,0206h,0207h
    DW 0300h,0301h,0302h,0303h,0304h,0305h,0306h,0307h
    DW 0400h,0401h,0402h,0403h,0404h,0405h,0406h,0407h
    DW 0500h,0501h,0502h,0503h,0504h,0505h,0506h,0507h
    DW 0600h,0601h,0602h,0603h,0604h,0605h,0606h,0607h
    DW 0700h,0701h,0702h,0703h,0704h,0705h,0706h,0707h
    DW 0800h,0801h,0802h,0803h,0804h,0805h,0806h,0807h
    DW 0900h,0901h,0902h,0903h,0904h,0905h,0906h,0907h
    DW 0A00h,0A01h,0A02h,0A03h,0A04h,0A05h,0A06h,0A07h
    DW 0B00h,0B01h,0B02h,0B03h,0B04h,0B05h,0B06h,0B07h
    DW 0C00h,0C01h,0C02h,0C03h,0C04h,0C05h,0C06h,0C07h
    DW 0D00h,0D01h,0D02h,0D03h,0D04h,0D05h,0D06h,0D07h
    DW 0E00h,0E01h,0E02h,0E03h,0E04h,0E05h,0E06h,0E07h
    DW 0F00h,0F01h,0F02h,0F03h,0F04h,0F05h,0F06h,0F07h
    DW 1000h,1001h,1002h,1003h,1004h,1005h,1006h,1007h
    DW 1100h,1101h,1102h,1103h,1104h,1105h,1106h,1107h
    DW 1200h,1201h,1202h,1203h,1204h,1205h,1206h,1207h
    DW 1300h,1301h,1302h,1303h,1304h,1305h,1306h,1307h
    DW 1400h,1401h,1402h,1403h,1404h,1405h,1406h,1407h
    DW 1500h,1501h,1502h,1503h,1504h,1505h,1506h,1507h
    DW 1600h,1601h,1602h,1603h,1604h,1605h,1606h,1607h
    DW 1700h,1701h,1702h,1703h,1704h,1705h,1706h,1707h

CURSOR_GFX:
    DB 00000000b
    DB 00000000b
    DB 00100010b
    DB 00011100b
    DB 00011100b
    DB 00011100b
    DB 00100010b
    DB 00000000b
KEY_PREVIOUS:   DEFB    00H       

 CELL_FILL_Y0: DB 0
 CELL_FILL_Y1: DB 0


