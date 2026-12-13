# CATYA-8 v1.0 — sem pseudo-instrucoes

## Regra do assembler

O assembler aceita somente instrucoes reais da ISA CATYA-8.

Nao existem pseudo-instrucoes como:

```asm
LD D, SWITCH_LO
ST LED_LO, D
JMP loop
```

O programa deve explicitar as instrucoes reais:

```asm
LDI A, SWITCH_LO
LD  D, [A]

LDI A, LED_LO
ST  [A], D

LDI A, loop
JMP A
```

Assim, cada linha do Assembly corresponde exatamente a uma instrucao executada
pela CPU e a um STEP no modo DEBUG.

## Instrucoes reais suportadas

```text
NOP
HALT

LDI A, imm8

MOV D, A
MOV A, D
LD  D, [A]
ST  [A], D

ADD D, A
ADD D, [A]
SUB D, A
SUB D, [A]
AND D, A
AND D, [A]
OR  D, A
OR  D, [A]
XOR D, A
XOR D, [A]

INC D
DEC D
CLR D
NOT D

CMP D, A
CMP D, [A]

JMP A
JZ  A
JNZ A
```

## Labels

Labels continuam suportados como operandos de `LDI`:

```asm
loop:
    ...

    LDI A, loop
    JMP A
```

## Saidas

```bash
python tools/catya-asm.py examples/switch_led.asm -o program
```

gera:

- `program.bin`
- `program.hex`
- `program.lst`
- `program.txt`

## Debug

A relacao entre Assembly e STEP agora e 1:1.

Exemplo:

```asm
LDI A, SWITCH_LO
LD  D, [A]
```

STEP 1 executa `LDI A, SWITCH_LO`.
STEP 2 executa `LD D, [A]`.

`LDI` ocupa dois bytes na memoria de programa, mas continua sendo uma unica
instrucao.
