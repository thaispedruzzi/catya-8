# CATYA-8 — Nexys A7 fisica

Top: `catya8_nexys_hw`

Arquivos:
- `hdl/catya8_core.vhd`
- `hdl/catya8_nexys_hw.vhd`

Clock:
- entrada `CLK100MHZ`
- CPU/UI com clock-enable de 500 Hz
- display com clock-enable separado

LEDs:
- LED13..0 = periferico CATYA-8
- LED15..14 = modo
  - 01 PROGRAM
  - 10 RUN
  - 11 DEBUG

Mapa:
- D2 LED_LO -> LED7..0
- D3 LED_HI[5:0] -> LED13..8
