; ============================================================================
; DRAW_SPRITE: Draws the cursor (Sprite 0) and sets stop-marker at Sprite 2
; ============================================================================
DRAW_SPRITE:
    DI                      ; Prevent MOS ISR from resetting VDP address latch!

    ; 1. Write 8x8 Pattern 0 to VRAM 3800h
    LD A, 00h
    OUT (VDP_CTRL), A
    NOP
    NOP
    LD A, 38h | 40h
    OUT (VDP_CTRL), A
    NOP
    NOP

    LD HL, CURSOR_GFX
    LD B, 8
PAT_LOOP:
    LD A, (HL)              ; 7 T-states
    OUT (VDP_DATA), A       ; 11 T-states
    NOP                     ; 4 T-states
    NOP                     ; 4 T-states
    INC HL                  ; 6 T-states
    DJNZ PAT_LOOP           ; 13 T-states -> Total loop = 45 T-states (Safe!)

    ; 2. Write Sprite 0 Attributes to VRAM 1B00h (1Bh + 40h = 5Bh)
    LD A, 00h
    OUT (VDP_CTRL), A
    NOP
    NOP
    LD A, 5Bh
    OUT (VDP_CTRL), A
    NOP
    NOP

    LD A, (SPRITE_Y)        ; Sprite 0: Y
    OUT (VDP_DATA), A
    NOP
    NOP

    LD A, (SPRITE_X)        ; Sprite 0: X
    OUT (VDP_DATA), A
    NOP
    NOP

    LD A, 0                 ; Sprite 0: Pattern 0
    OUT (VDP_DATA), A
    NOP
    NOP

    LD A, 9                 ; Sprite 0: Colour 9 (Red)
    OUT (VDP_DATA), A
    NOP
    NOP

    ; 3. Skip Sprites 1..4 (1B04h-1B13h) and put D0h stop-marker into Sprite 5 (1B14h)
    LD A, 14h               ; Low byte of 1B14h (Sprite 5 Attribute entry: 5 * 4 = 20 = 14h)
    OUT (VDP_CTRL), A
    NOP
    NOP
    LD A, 5Bh               ; High byte (1Bh | 40h = 5Bh)
    OUT (VDP_CTRL), A
    NOP
    NOP

    LD A, (SPRITE_STOP_MARKER) ; Sprite 5: Y = 208 (D0h) -> Hides Sprites 5..31
    OUT (VDP_DATA), A
    NOP
    NOP

    EI                      ; Safe to re-enable interrupts now
    RET

; ============================================================================
; DRAW_SPRITE: Uploads an 8x8 pattern AND writes sprite attributes in one go
; Inputs:
;   A  = Sprite & Pattern Index (0..31)
;   B  = Y Position (0D0h hides this sprite and all higher-numbered ones)
;   C  = X Position
;   E  = Colour (0..15, OR with 80h for Early Clock / -32px X offset)
;   HL = Pointer to 8 bytes of pattern data in RAM
; Destroys: A, D, HL (B, C, E preserved)
; ============================================================================
DRAW_SPRITE_FLEXIBLE:
    LD D, A                 ; Save Sprite Index in D

    ; 1. Calculate Pattern VRAM Address: 3800h + (Index * 8)
    ADD A, A
    ADD A, A
    ADD A, A

    DI
    OUT (09h), A            ; Low byte of Pattern VRAM address
    NOP
    NOP
    LD A, 38h | 40h         ; High byte (78h)
    OUT (09h), A
    NOP
    NOP

    ; Write 8 bytes of Pattern Data
    PUSH BC
    LD B, 8
.pat_loop:
    LD A, (HL)              ; 7 T-states
    OUT (08h), A            ; 11 T-states
    NOP                     ; 4 T-states
    NOP                     ; 4 T-states (extra safety margin)
    INC HL                  ; 6 T-states
    DJNZ .pat_loop          ; 13 T-states
    POP BC

    ; 2. Calculate Attribute VRAM Address: 1B00h + (Index * 4)
    LD A, D
    ADD A, A
    ADD A, A

    OUT (09h), A            ; Low byte of Attribute VRAM address
    NOP
    NOP
    LD A, 1Bh | 40h         ; High byte (5Bh)
    OUT (09h), A
    NOP
    NOP

    ; Write 4 Sprite Attribute Bytes
    LD A, B                 ; 1. Y Position
    OUT (08h), A
    NOP
    NOP

    LD A, C                 ; 2. X Position
    OUT (08h), A
    NOP
    NOP

    LD A, D                 ; 3. Pattern Number
    OUT (08h), A
    NOP
    NOP

    LD A, E                 ; 4. Colour
    OUT (08h), A
    NOP
    NOP

    EI
    RET

; ============================================================================
; DRAW_PREVIEW_SPRITE: Draws 8x8 preview (Sprite 1) or 16x16 preview (Sprites 1-4)
; ============================================================================
DRAW_PREVIEW_SPRITE:
    ; Always draw Quadrant 1 (Top-Left) as Sprite 1 at (X=50, Y=150)
    LD A, 1                 ; Sprite & Pattern 1
    LD B, 150               ; Y = 150
    LD C, 50                ; X = 50
    LD E, 15                ; Colour = White
    LD HL, ROWS             ; Quadrant 1 (Top-Left)
    CALL DRAW_SPRITE_FLEXIBLE

    ; Check if we are in 8x8 or 16x16 mode
    LD A, (GRID_SIZE)
    CP 8
    JR NZ, DRAW_16x16
    ; In 8x8 mode, hide Sprites 2..4 by placing D0h stop-marker at Sprite 2 (1B08h)
    DI
    LD A, 08h               ; 1B08h = Sprite 2
    OUT (VDP_CTRL), A
    NOP
    NOP
    LD A, 5Bh
    OUT (VDP_CTRL), A
    NOP
    NOP
    LD A, 0D0h
    OUT (VDP_DATA), A
    NOP
    NOP
    EI
    RET

DRAW_16x16:
    ; Quadrant 2 (Bottom-Left: ROWS + 8) -> Sprite 2 at (X=50, Y=158)
    LD A, 2
    LD B, 158
    LD C, 50
    LD E, 15
    LD HL, ROWS + 8
    CALL DRAW_SPRITE_FLEXIBLE

    ; Quadrant 3 (Top-Right: ROWS + 16) -> Sprite 3 at (X=58, Y=150)
    LD A, 3
    LD B, 150
    LD C, 58
    LD E, 15
    LD HL, ROWS + 16
    CALL DRAW_SPRITE_FLEXIBLE

    ; Quadrant 4 (Bottom-Right: ROWS + 24) -> Sprite 4 at (X=58, Y=158)
    LD A, 4
    LD B, 158
    LD C, 58
    LD E, 15
    LD HL, ROWS + 24
    CALL DRAW_SPRITE_FLEXIBLE
    RET