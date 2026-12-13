; CATYA-8
; Copia SW13..0 para LED13..0.

loop:
    LDI A, SWITCH_LO
    LD  D, [A]

    LDI A, LED_LO
    ST  [A], D

    LDI A, SWITCH_HI
    LD  D, [A]

    LDI A, LED_HI
    ST  [A], D

    LDI A, loop
    JMP A
