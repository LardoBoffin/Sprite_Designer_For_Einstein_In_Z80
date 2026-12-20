# Sprite Designer for the Tatung Einstein in Z80

A simple sprite designer in Z80 for the Tatung Einstein TC01. Currently working on V1.0.

As ever this is AI assisted - AI provided the routines to set up the display and draw a line. The VDP is still a mystery to me...

Road map:

V1.0 - 8 by 8 grid and show values on the screen.

Use WASD to move around, with autorepeat supported.   
Press P to paint the current cell. Hold P and move to continuously paint.  
Press T to toggle the current cell (set if not set / unset if set). Hold T and move to continuously toggle.  
Press C to clear the current cell. Hold C and move to continuously clear.

V1.1 - load and save data to a file.

V1.2 - Options for 8 by 8 or 16 by 16 grid size. Option to have a file with multiple sprites. Use a .ini file to save configuration (grid size and last used file).

V1.3 - Font designer - create a file with the full existing Tatung characters. Ensure it works with 8 by 6 and 8 by 8.
