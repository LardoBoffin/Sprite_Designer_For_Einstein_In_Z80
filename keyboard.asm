POLL_MAIN_MENU:

 	RST     8
        DEFB    181         ; ZKSCAN

        OR      A
        JR      Z,POLL_MAIN_MENU

        AND     5FH         ; Convert lowercase to uppercase

        CP      'W'
        CALL    Z,MOVE_UP

        CP      'A'
        CALL    Z,MOVE_LEFT

        CP      'S'
        CALL    Z,MOVE_DOWN

        CP      'D'
        CALL    Z,MOVE_RIGHT

        CP      'P'
        CALL    Z,MOVE_RIGHT
        
WAIT_KEY_RELEASE:

        RST     8
        DEFB    181         ; ZKSCAN

        OR      A
        JR      NZ,WAIT_KEY_RELEASE
                
        JP POLL_MAIN_MENU
