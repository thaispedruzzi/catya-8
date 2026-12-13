# CATYA-8

**CATYA-8** é um microcontrolador educacional de 8 bits desenvolvido para o ensino de arquitetura de computadores, sistemas embarcados, descrição de hardware e programação em baixo nível.

O projeto foi pensado para permitir que o estudante trabalhe inicialmente com a CATYA-8 como um microcontrolador, utilizando sua documentação técnica para compreender registradores, mapa de memória, periféricos e conjunto de instruções. Posteriormente, a implementação em VHDL pode ser estudada para relacionar esses conceitos à arquitetura interna do hardware.

A arquitetura da CATYA-8 é inspirada em processadores educacionais simples, como o processador Hack do projeto Nand2Tetris, mas utiliza uma linguagem Assembly mais próxima da encontrada em microcontroladores convencionais.

## Arquitetura

A CATYA-8 possui arquitetura Harvard, com memórias de programa e de dados separadas.

Características principais:

- caminho de dados de 8 bits;
- memória de programa de 256 × 8 bits;
- espaço de endereçamento de dados de 256 bytes;
- contador de programa (`PC`) de 8 bits;
- registradores `A` e `D` de 8 bits;
- flag de zero (`Z`);
- periféricos mapeados em memória;
- instruções de 1 ou 2 bytes;
- implementação em VHDL;
- suporte à execução, programação e depuração na FPGA.

O estado visível ao programador é composto por:

```text
A   registrador de endereço/dados
D   registrador principal de dados
PC  contador de programa
Z   flag de zero
```

O símbolo `M` utilizado na descrição da arquitetura representa o conteúdo da posição de memória apontada por `A`:

```text
M = MEM[A]
```

Na linguagem Assembly da CATYA-8, esse acesso é representado por `[A]`.

## Organização do sistema

A implementação da CATYA-8 pode ser vista como:

```text
CATYA-8 Microcontroller
│
├── CPU
│   ├── ALU
│   ├── registrador A
│   ├── registrador D
│   ├── PC
│   └── flag Z
│
├── Program Memory
│
├── Data Memory
│
└── Memory-Mapped Peripherals
    ├── Switch Interface
    ├── LED Interface
    └── 7-Segment Display Interface
```

Os periféricos fazem parte do espaço de endereçamento de dados. Portanto, as mesmas instruções utilizadas para acessar memória são utilizadas para acessar entradas e saídas.

Por exemplo:

```asm
LDI A, SWITCH_LO
LD  D, [A]
```

A primeira instrução carrega em `A` o endereço do periférico `SWITCH_LO`. A segunda lê o valor disponível nesse endereço para o registrador `D`.

## Mapa de periféricos

| Endereço | Nome | Acesso | Descrição |
|---|---|---|---|
| `0xC2` | `SWITCH_LO` | R | `SW7..SW0` |
| `0xC3` | `SWITCH_HI` | R | `SW15..SW8` |
| `0xD0` | `DISP_LO` | R/W | byte inferior do display |
| `0xD1` | `DISP_HI` | R/W | byte superior do display |
| `0xD2` | `LED_LO` | R/W | `LED7..LED0` |
| `0xD3` | `LED_HI` | R/W | bits 5..0 → `LED13..LED8` |

Os bits 7 e 6 de `LED_HI` são reservados e são lidos como zero.

Na interface da Nexys A7, `LED13..LED0` são dedicados aos periféricos de saída da CATYA-8. `LED15` e `LED14` são reservados para indicar o modo de operação do sistema.

## Conjunto de instruções

A CATYA-8 possui um conjunto reduzido de instruções.

### Controle e transferência

```text
NOP
HALT

LDI A, imm8

LD  D, [A]
ST  [A], D

MOV D, A
MOV A, D
```

### Aritméticas e lógicas

```text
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
NOT D
CLR D

CMP D, A
CMP D, [A]
```

### Desvios

```text
JMP A
JZ  A
JNZ A
```

O assembler aceita apenas instruções reais da arquitetura. Não são utilizadas pseudo-instruções. Dessa forma, cada instrução escrita no código-fonte corresponde diretamente a uma instrução executada pela CATYA-8.

A instrução `LDI` possui dois bytes: um byte de opcode e um byte contendo o valor imediato.

## Flag Z

A CATYA-8 possui, na versão atual, uma única flag:

```text
Z = 1  quando o resultado da operação é zero
Z = 0  caso contrário
```

As seguintes instruções alteram `Z`:

```text
ADD SUB AND OR XOR INC DEC NOT CLR CMP
```

As demais instruções preservam seu valor.

Isso permite, por exemplo:

```asm
CMP D, A
LDI A, igual
JZ A
```

Como `LDI` não modifica `Z`, o resultado da comparação continua disponível para a instrução de desvio.

## Exemplo

O programa abaixo lê os switches e copia seus valores para os LEDs:

```asm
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
```

O exemplo também demonstra o funcionamento do I/O mapeado em memória: `SWITCH_LO`, `SWITCH_HI`, `LED_LO` e `LED_HI` são endereços no espaço de dados da CATYA-8.

## Modos de operação

A implementação para a Nexys A7 possui três modos:

| `LED15` | `LED14` | Modo |
|---:|---:|---|
| 0 | 1 | PROGRAM |
| 1 | 0 | RUN |
| 1 | 1 | DEBUG |

### PROGRAM

Permite inserir manualmente bytes na memória de programa utilizando os switches e botões da placa.

O display apresenta:

```text
AA _ MM _ DD
```

onde:

- `AA` — endereço selecionado;
- `MM` — byte atualmente armazenado nesse endereço;
- `DD` — byte presente em `SW7..SW0`.

### RUN

Executa continuamente o programa armazenado na memória de programa.

Os registradores de display `DISP_HI` e `DISP_LO` controlam os quatro dígitos da direita do display de sete segmentos.

Os LEDs `LED13..LED0` apresentam continuamente o estado dos periféricos `LED_HI` e `LED_LO`.

### DEBUG

Permite executar uma instrução por vez.

O display apresenta:

```text
AA DD PP II
```

onde:

- `AA` — registrador `A`;
- `DD` — registrador `D`;
- `PP` — contador de programa (`PC`);
- `II` — byte da próxima instrução a ser executada.

Uma instrução `LDI A, imm8`, embora ocupe dois bytes na memória, corresponde a uma única instrução e é executada em um único passo de depuração.

## Assembler

O assembler da CATYA-8 está localizado em:

```text
tools/catya-asm.py
```

Exemplo de uso:

```bash
python tools/catya-asm.py examples/switch_led.asm -o program
```

São produzidos arquivos para diferentes formas de utilização do programa, incluindo representação binária, hexadecimal, listagem e tabela para programação manual.

Mais informações estão disponíveis em:

```text
README_ASSEMBLER.md
```
## Testando a CATYA-8 no HDLBoard

A CATYA-8 pode ser simulada no **HDLBoard** utilizando a placa virtual **Nexys A7**. A versão destinada ao simulador utiliza o sinal `CLOCK_500Hz` fornecido pelo próprio HDLBoard, permitindo executar o microcontrolador lentamente e acompanhar seu estado pela interface da placa.

### 1. Arquivos necessários

Para a simulação, utilize os arquivos VHDL disponíveis em `hdl/`:

```text
hdl/
├── catya8_core.vhd
└── catya8_nexys.vhd
```

O arquivo `catya8_core.vhd` contém a implementação do núcleo da CATYA-8, enquanto `catya8_nexys.vhd` implementa a interface com a Nexys A7 virtual.

O arquivo `catya8_nexys_hw.vhd` é destinado à implementação na placa física e **não é necessário para a simulação no HDLBoard**.

### 2. Criando o projeto no HDLBoard

No HDLBoard:

1. crie um novo projeto utilizando a placa **Nexys A7**;
2. adicione `catya8_core.vhd`;
3. adicione `catya8_nexys.vhd`;
4. utilize `catya8_nexys` como entidade de topo;
5. compile/inicie a simulação.

A versão de simulação utiliza:

```vhdl
CLOCK_500Hz
```

Esse sinal é disponibilizado pelo HDLBoard exclusivamente para simulação. Portanto, é esperado que a ferramenta informe que `CLOCK_500Hz` não corresponde a um pino existente na Nexys A7 física.

### 3. Escolhendo um programa

Os programas de exemplo estão disponíveis em:

```text
examples/
```

Por exemplo:

```text
examples/switch_led.asm
```

O programa pode ser montado com:

```bash
python tools/catya-asm.py examples/switch_led.asm -o program
```

O assembler gera, entre outros arquivos:

```text
program.hex
program.lst
program.txt
```

Para a programação manual no HDLBoard, `program.txt` apresenta os bytes associados a cada endereço da memória de programa.

Por exemplo, o programa `switch_led.asm` corresponde a:

```text
Endereço   Byte
00         10
01         C2
02         C0
03         10
04         D2
05         A1
06         10
07         C3
08         C0
09         10
0A         D3
0B         A1
0C         10
0D         00
0E         20
```

### 4. Entrando no modo PROGRAM

Pressione **BTNL** para colocar a CATYA-8 no modo `PROGRAM`.

Nesse modo:

```text
LED15..14 = 01
```

O display apresenta:

```text
AA _ MM _ DD
```

onde:

| Campo | Significado |
|---|---|
| `AA` | endereço selecionado da memória de programa |
| `MM` | byte atualmente armazenado nesse endereço |
| `DD` | byte presente em `SW7..SW0` |

Os controles disponíveis são:

| Controle | Função |
|---|---|
| `SW7..SW0` | define o byte a ser gravado |
| `BTNC` | grava o byte e avança para o próximo endereço |
| `BTNU` | incrementa o endereço sem gravar |
| `BTND` | decrementa o endereço sem gravar |
| `BTNL` | retorna ao modo PROGRAM e ao endereço `0x00` |
| `BTNR` | inicia a execução em RUN e reinicia a CPU |

### 5. Carregando o programa manualmente

Para cada linha de `program.txt`:

1. confira o endereço `AA` mostrado no display;
2. configure `SW7..SW0` com o byte indicado;
3. confira o valor em `DD`;
4. pressione `BTNC`.

Ao pressionar `BTNC`, o byte é gravado e o endereço é incrementado automaticamente.

Por exemplo, para carregar:

```text
00  10
01  C2
02  C0
```

configure inicialmente:

```text
SW7..SW0 = 00010000
             0x10
```

e pressione `BTNC`.

Depois:

```text
SW7..SW0 = 11000010
             0xC2
```

e pressione novamente `BTNC`.

Por fim:

```text
SW7..SW0 = 11000000
             0xC0
```

e pressione `BTNC`.

Repita o procedimento até o último byte do programa.

O campo `MM` permite conferir o conteúdo já armazenado em cada posição. `BTNU` e `BTND` podem ser utilizados para navegar pela memória sem alterar seu conteúdo.

### 6. Executando o programa

Depois de carregar todos os bytes, pressione **BTNR**.

A CATYA-8 entra no modo `RUN`:

```text
LED15..14 = 10
```

e começa a executar o programa a partir do endereço `0x00`.

No exemplo `switch_led.asm`, os switches são lidos através dos periféricos `SWITCH_LO` e `SWITCH_HI`, e seus valores são escritos em `LED_LO` e `LED_HI`.

Assim, alterar os switches da placa deve alterar os LEDs correspondentes:

```text
SW7..SW0   → LED7..LED0
SW13..SW8  → LED13..LED8
```

`LED15` e `LED14` não fazem parte desse periférico: eles continuam indicando o modo de operação.

### 7. Executando passo a passo

Também é possível acompanhar a execução de cada instrução.

A partir de `RUN`, pressione **BTNC** para entrar no modo `DEBUG`.

Nesse modo:

```text
LED15..14 = 11
```

e o display passa a apresentar:

```text
AA DD PP II
```

onde:

| Campo | Significado |
|---|---|
| `AA` | conteúdo do registrador `A` |
| `DD` | conteúdo do registrador `D` |
| `PP` | conteúdo do `PC` |
| `II` | byte da próxima instrução a ser executada |

Pressione **BTNC** para executar um `STEP`.

Cada `STEP` executa exatamente uma instrução da CATYA-8.

Por exemplo, para:

```asm
LDI A, SWITCH_LO
LD  D, [A]
```

o estado inicial pode ser:

```text
A=00  D=00  PC=00  IR=10
```

Após o primeiro `STEP`:

```text
A=C2  D=00  PC=02  IR=C0
```

A primeira instrução carregou o endereço de `SWITCH_LO` (`0xC2`) em `A`.

Após o segundo `STEP`, supondo `SW7..SW0 = 0x7F`:

```text
A=C2  D=7F  PC=03  IR=10
```

A instrução `LD D,[A]` leu então o periférico localizado em `0xC2` e colocou seu valor em `D`.

Esse modo permite acompanhar diretamente a relação entre o programa Assembly, os bytes armazenados na memória e as alterações no estado interno do microcontrolador.

### 8. Retornando aos outros modos

Durante a depuração:

```text
BTNC → executa a próxima instrução
BTNR → retorna para RUN
BTNL → retorna para PROGRAM
```

O estado dos LEDs de modo permite identificar rapidamente o estado atual:

```text
LED15 LED14

  0     1    PROGRAM
  1     0    RUN
  1     1    DEBUG
```

> **Nota:** `CLOCK_500Hz` é um recurso do simulador HDLBoard. Para utilizar a CATYA-8 em uma Nexys A7 física, utilize a implementação específica para hardware (`catya8_nexys_hw.vhd`), baseada no clock `CLK100MHZ`.

## Implementação em FPGA

Os arquivos VHDL estão no diretório:

```text
hdl/
```

O projeto possui suporte ao simulador HDLBoard e à placa Nexys A7.

Na simulação, o HDLBoard disponibiliza o sinal `CLOCK_500Hz`. Esse sinal não existe fisicamente na Nexys A7. Na implementação para a placa real, o clock de 100 MHz é utilizado e sinais de habilitação são gerados internamente.

Mais informações estão disponíveis em:

```text
README_HW.md
```

## Estrutura do repositório

```text
CATYA-8/
├── hdl/
│   ├── catya8_core.vhd
│   ├── catya8_nexys.vhd
│   └── catya8_nexys_hw.vhd
│
├── tools/
│   └── catya-asm.py
│
├── examples/
│
├── docs/
│
├── README.md
├── README_ASSEMBLER.md
└── README_HW.md
```

## Documentação

A documentação técnica da CATYA-8 está sendo organizada no diretório `docs/`.

Ela descreve a arquitetura do microcontrolador, modelo do programador, organização das memórias, mapa de periféricos, conjunto de instruções, codificação das instruções, modos de operação e exemplos de programação.

A documentação deve ser considerada a especificação da arquitetura da CATYA-8. A implementação em VHDL realiza essa especificação em hardware.

## Uso de Inteligência Artificial

Ferramentas de Inteligência Artificial generativa foram utilizadas como apoio durante o desenvolvimento da CATYA-8, principalmente para discussão e revisão de decisões de arquitetura, auxílio na implementação e revisão de código VHDL, desenvolvimento das ferramentas de software, organização da documentação e elaboração de exemplos.

As decisões de projeto, especificação da arquitetura, validação do funcionamento e revisão dos artefatos produzidos permaneceram sob responsabilidade da autora do projeto.

Conteúdo gerado ou modificado com auxílio de IA foi revisado antes de sua incorporação ao repositório.

## Licença

O código-fonte da CATYA-8, incluindo a implementação em VHDL, o assembler e
as demais ferramentas de software, é disponibilizado sob a licença **MIT**.

A documentação, diagramas, exemplos didáticos e demais materiais do projeto
são disponibilizados sob a licença **Creative Commons
Atribuição-CompartilhaIgual 4.0 Internacional (CC BY-SA 4.0)**.

Consulte os arquivos de licença do repositório para os termos completos.
