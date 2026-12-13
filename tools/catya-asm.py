#!/usr/bin/env python3
import argparse
import re
from pathlib import Path

SYMBOLS = {
    "SWITCH_LO": 0xC2,
    "SWITCH_HI": 0xC3,
    "DISP_LO":   0xD0,
    "DISP_HI":   0xD1,
    "LED_LO":    0xD2,
    "LED_HI":    0xD3,
}

REAL = {
    "NOP":       [0x00],
    "HALT":      [0x01],

    "MOV D,A":   [0x80],
    "LD D,[A]":  [0xC0],
    "MOV A,D":   [0x91],
    "ST [A],D":  [0xA1],

    "ADD D,A":   [0x82],
    "ADD D,[A]": [0xC2],

    "SUB D,A":   [0x83],
    "SUB D,[A]": [0xC3],

    "AND D,A":   [0x85],
    "AND D,[A]": [0xC5],

    "OR D,A":    [0x86],
    "OR D,[A]":  [0xC6],

    "XOR D,A":   [0x87],
    "XOR D,[A]": [0xC7],

    "INC D":     [0x88],
    "DEC D":     [0x89],
    "CLR D":     [0x8C],
    "NOT D":     [0x8E],

    "CMP D,A":   [0xB3],
    "CMP D,[A]": [0xF3],

    "JMP A":     [0x20],
    "JZ A":      [0x21],
    "JNZ A":     [0x22],
}

def clean(line):
    return line.split(";", 1)[0].strip()

def norm(line):
    line = line.upper().strip()
    line = re.sub(r"\s*,\s*", ",", line)
    line = re.sub(r"\s+", " ", line)
    return line

def parse_value(token, labels):
    t = token.strip()
    u = t.upper()

    if u in SYMBOLS:
        return SYMBOLS[u]

    if u in labels:
        return labels[u]

    try:
        value = int(t, 0)
    except ValueError as e:
        raise ValueError(f"simbolo/valor desconhecido: {token}") from e

    if not 0 <= value <= 0xFF:
        raise ValueError(f"valor fora de 8 bits: {token}")

    return value

def instruction_size(line):
    n = norm(line)

    if n.startswith("LDI A,"):
        return 2

    if n in REAL:
        return len(REAL[n])

    raise ValueError(f"instrucao desconhecida: {line}")

def encode(line, labels):
    n = norm(line)

    if n in REAL:
        return REAL[n]

    m = re.fullmatch(r"LDI A,(.+)", n)
    if m:
        return [0x10, parse_value(m.group(1), labels)]

    raise ValueError(f"instrucao desconhecida: {line}")

def assemble(text):
    labels = {}
    entries = []
    pc = 0

    # Passo 1: labels
    for lineno, raw in enumerate(text.splitlines(), 1):
        line = clean(raw)
        if not line:
            continue

        if ":" in line:
            label, rest = line.split(":", 1)
            label = label.strip().upper()

            if not re.fullmatch(r"[A-Z_][A-Z0-9_]*", label):
                raise ValueError(f"linha {lineno}: label invalido: {label}")

            if label in labels:
                raise ValueError(f"linha {lineno}: label duplicado: {label}")

            labels[label] = pc
            line = rest.strip()

            if not line:
                continue

        size = instruction_size(line)
        entries.append((lineno, pc, line))
        pc += size

    if pc > 256:
        raise ValueError(f"programa ocupa {pc} bytes; maximo = 256")

    # Passo 2: codificacao
    image = []
    listing = []

    for lineno, addr, line in entries:
        try:
            data = encode(line, labels)
        except ValueError as e:
            raise ValueError(f"linha {lineno}: {e}") from e

        image.extend(data)
        listing.append((addr, data, line))

    return bytes(image), listing

def write_outputs(source_text, outbase):
    image, listing = assemble(source_text)

    Path(str(outbase) + ".bin").write_bytes(image)

    Path(str(outbase) + ".hex").write_text(
        "".join(f"{b:02X}\n" for b in image),
        encoding="ascii"
    )

    Path(str(outbase) + ".lst").write_text(
        "\n".join(
            f"{addr:02X}  {' '.join(f'{b:02X}' for b in data):<8}  {line}"
            for addr, data, line in listing
        ) + "\n",
        encoding="utf-8"
    )

    Path(str(outbase) + ".txt").write_text(
        "Addr  Byte\n"
        "----  ----\n" +
        "\n".join(f"{i:02X}    {b:02X}" for i, b in enumerate(image)) +
        "\n",
        encoding="ascii"
    )

    return image, listing

def main():
    parser = argparse.ArgumentParser(description="Assembler CATYA-8 v1.0")
    parser.add_argument("source", help="arquivo .asm")
    parser.add_argument("-o", "--output", default="program")
    args = parser.parse_args()

    source = Path(args.source).read_text(encoding="utf-8")
    image, listing = write_outputs(source, Path(args.output))

    print(f"{len(image)} bytes")
    for addr, data, line in listing:
        print(f"{addr:02X}: {' '.join(f'{b:02X}' for b in data):<8} {line}")

if __name__ == "__main__":
    main()
