# CATYA-8 v1.0 — DEBUG + assembler

Top entity: `catya8_nexys`

## PROGRAM
- LED14 = PROGRAM
- SW7..0 = byte a gravar
- BTNC = grava + auto-incrementa
- BTNU/BTND = navega
- display: `AA _ MM _ DD`
  - AA = endereco
  - MM = byte ja gravado
  - DD = byte nos switches

## RUN
- LED15 = RUN
- CPU roda continuamente
- 4 displays da direita = periferico de display

## DEBUG
A partir de RUN, pressione BTNC.
- LED12 = DEBUG
- LED13 = Z
- BTNC = STEP
- BTNR = RUN
- BTNL = PROGRAM
- display: `AA DD PP II`
  - A, D, PC e IR
- `LDI A,imm8` conta como uma instrucao: um STEP avanca PC em 2.

## Assembler
`python tools/catya-asm.py examples/switch_display.asm -o program`

Saidas:
- `.bin`: futuro loader UART da FPGA
- `.hex`: bytes hex
- `.lst`: listing
- `.txt`: tabela Addr/Byte para programacao manual


## Periferico de LEDs

Os LEDs nao possuem dupla funcao.

```text
LED13..0   = periferico de saida da CATYA-8
LED15..14  = indicador de modo
```

Indicacao de modo:

```text
LED15 LED14
  0     1   PROGRAM
  1     0   RUN
  1     1   DEBUG
```

Mapa de memoria:

```text
D2 LED_LO   R/W   LED7..0
D3 LED_HI   R/W   bits 5..0 -> LED13..8
                     bits 7..6 reservados, leitura = 0
```

O estado de `LED13..0` e preservado e exibido em PROGRAM, RUN e DEBUG.

Exemplo:

```asm
loop:
    LD D, SWITCH_LO
    ST LED_LO, D
    LD D, SWITCH_HI
    ST LED_HI, D
    JMP loop
```
