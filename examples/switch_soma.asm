; CATYA-8
; Mostra SW15..0 nos quatro displays.

loop:
    LDI A, SWITCH_LO
    LD  D, [A]

    LDI A, DISP_LO
    ST  [A], D

    LDI A, SWITCH_HI
    LD  D, [A]

    LDI A, DISP_HI
    ST  [A], D

    LDI A, loop
    JMP A
