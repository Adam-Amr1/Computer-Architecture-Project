#!/usr/bin/env python3
"""Assembler for the CMPS301 Team 8 processor. All numbers are hex."""
import argparse
import re
import sys

DEPTH = 4096

# mnemonic: (opcode, operand kinds, fields each operand fills)
ISA = {
    "NOP": (0, "", []), "HLT": (1, "", []), "SETC": (2, "", []),
    "RET": (3, "", []), "RTI": (4, "", []),
    "NOT": (5, "r", [("d", "a")]), "INC": (6, "r", [("d", "a")]),
    "OUT": (7, "r", [("a",)]), "IN": (8, "r", [("d",)]),
    "MOV": (9, "rr", [("d",), ("a",)]),
    "SWAP": (10, "rr", [("d", "b"), ("a",)]),
    "ADD": (11, "rrr", [("d",), ("a",), ("b",)]),
    "SUB": (12, "rrr", [("d",), ("a",), ("b",)]),
    "AND": (13, "rrr", [("d",), ("a",), ("b",)]),
    "IADD": (14, "rri", [("d",), ("a",), ("i",)]),
    "LDM": (15, "ri", [("d",), ("i",)]),
    "PUSH": (16, "r", [("b",)]), "POP": (17, "r", [("d",)]),
    "LDD": (18, "rm", [("d",), ("i", "a")]),
    "STD": (19, "rm", [("b",), ("i", "a")]),
    "JZ": (20, "i", [("i",)]), "JN": (21, "i", [("i",)]),
    "JC": (22, "i", [("i",)]), "JMP": (23, "i", [("i",)]),
    "CALL": (24, "i", [("i",)]), "INT": (25, "i", [("i",)]),
    "CMP": (26, "rr", [("a",), ("b",)]),
    "SHL": (27, "ri", [("d", "a"), ("i",)]),
    "SHR": (28, "ri", [("d", "a"), ("i",)]),
}


def number(text, limit):
    if not re.fullmatch(r"[0-9A-Fa-f]+", text):
        raise ValueError(f"bad hex number '{text}'")
    value = int(text, 16)
    if value >= limit:
        raise ValueError(f"number '{text}' out of range")
    return value


def register(text):
    if not re.fullmatch(r"[Rr][0-7]", text):
        raise ValueError(f"bad register '{text}'")
    return int(text[1])


def encode(mnemonic, operands):
    opcode, kinds, targets = ISA[mnemonic]
    if len(operands) != len(kinds):
        raise ValueError(f"{mnemonic} takes {len(kinds)} operand(s)")
    f = {"d": 0, "a": 0, "b": 0, "i": 0}
    for text, kind, names in zip(operands, kinds, targets):
        if kind == "r":
            values = [register(text)] * len(names)
        elif kind == "i":
            values = [number(text, 0x10000)]
        else:  # offset(Rs)
            m = re.fullmatch(r"(\w+)\s*\(\s*(\w+)\s*\)", text)
            if not m:
                raise ValueError(f"expected offset(Rs), got '{text}'")
            values = [number(m[1], 0x10000), register(m[2])]
        f.update(zip(names, values))
    if mnemonic == "INT" and f["i"] > 1:
        raise ValueError("INT index must be 0 or 1")
    return opcode << 27 | f["d"] << 24 | f["a"] << 21 | f["b"] << 18 | f["i"]


def assemble(lines):
    memory, address = {}, 0
    for line_no, raw in enumerate(lines, 1):
        line = raw.split("#")[0].strip()
        if not line:
            continue
        try:
            parts = line.split(None, 1)
            head = parts[0].upper()
            rest = parts[1] if len(parts) > 1 else ""
            if head == ".ORG":
                address = number(rest.strip(), DEPTH)
                continue
            if head in ISA:
                operands = [o.strip() for o in rest.split(",")] if rest else []
                word = encode(head, operands)
            else:  # raw data word, e.g. a vector address
                word = number(line, 1 << 32)
            if address >= DEPTH:
                raise ValueError("address past end of memory")
            if address in memory:
                raise ValueError(f"address {address:X} written twice")
            memory[address] = word
            address += 1
        except ValueError as error:
            sys.exit(f"line {line_no}: {error}")
    return memory


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source")
    parser.add_argument("-o", "--output", required=True)
    parser.add_argument("--mif", action="store_true", help="write Quartus MIF")
    args = parser.parse_args()
    with open(args.source) as f:
        memory = assemble(f)
    words = [f"{memory.get(i, 0):08X}" for i in range(DEPTH)]
    with open(args.output, "w") as f:
        if args.mif:
            f.write(f"DEPTH={DEPTH};\nWIDTH=32;\nADDRESS_RADIX=HEX;\n"
                    "DATA_RADIX=HEX;\nCONTENT BEGIN\n")
            f.writelines(f"{i:03X} : {w};\n" for i, w in enumerate(words))
            f.write("END;\n")
        else:
            f.write("\n".join(words) + "\n")


if __name__ == "__main__":
    main()
