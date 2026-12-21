"""Run ModelSim in a separate work directory, leaving GUI libraries alone."""
import os
import random
from pathlib import Path
import shutil
import subprocess
import sys

from regression import ROOT, check_assembler, assembler

BUILD = ROOT / "sim" / "work"


def image(name, lines):
    words = assembler.assemble(lines)
    with (BUILD / (name + ".mem")).open("w") as f:
        for address in range(4096):
            f.write(f"{words.get(address, 0):08X}\n")


def generated_tests(script):
    """Check shift boundaries, then compare mixed streams with sequential Python."""
    mask = 0xFFFFFFFF
    for op in ("SHL", "SHR"):
        for n in (0, 1, 31, 32):
            name = f"{op}{n}"
            lines = ["IN R0", "SETC", f"{op} R0,{n:X}", "OUT R0", "HLT"]
            image(name, [".org 0", "10", ".org 10"] + lines)
            a = 0x12345678
            k = n % 32
            value = (a << k) & mask if op == "SHL" else a >> k
            carry = 1 if k == 0 else (a >> (32-k if op == "SHL" else k-1)) & 1
            flags = 4*carry + 2*(value >> 31) + (value == 0)
            print(f"start_case {name} 0\nrun 300 ns", file=script)
            print(f"verify {name} {{{value} 0 0 0 0 0 0 0}} {flags} {value} 0 0 5", file=script)

    for seed in range(12):
        rng = random.Random(seed)
        regs = [rng.randrange(65536) for _ in range(7)] + [0]
        code = [f"LDM R{i},{v:X}" for i, v in enumerate(regs)]
        data = [0] * 16
        flags = 0
        for _ in range(120):
            op = rng.choice("ADD SUB AND IADD SWAP INC NOT MOV LDD STD CMP".split())
            d, a, b = (rng.randrange(7) for _ in range(3))
            x, y = regs[a], regs[b]
            if op in ("STD", "LDD"):
                slot = rng.randrange(len(data))
                code.append(f"{op} R{d},{0x500 + slot:X}(R7)")
                if op == "STD":
                    data[slot] = regs[d]
                else:
                    regs[d] = data[slot]
                continue
            if op in ("SWAP", "MOV"):
                code.append(f"{op} R{d},R{a}")
                if op == "SWAP":
                    regs[d], regs[a] = regs[a], regs[d]
                else:
                    regs[d] = x
                continue
            if op == "IADD":
                imm = rng.randrange(-32768, 32768)
                code.append(f"IADD R{d},R{a},{imm & 65535:X}")
                result = x + (imm & mask)
            elif op in ("NOT", "INC"):
                code.append(f"{op} R{d}")
                result = regs[d] ^ mask if op == "NOT" else regs[d] + 1
            elif op == "CMP":
                code.append(f"CMP R{a},R{b}")
                result = x - y
            else:
                code.append(f"{op} R{d},R{a},R{b}")
                result = {"ADD": x+y, "SUB": x-y, "AND": x & y}[op]
            carry = flags & 4 if op in ("AND", "NOT") else 4 * (result < 0 or result > mask)
            value = result & mask
            flags = carry + 2*(value >> 31) + (value == 0)
            if op != "CMP":
                regs[d] = value
        code.extend(["OUT R0", "HLT"])
        name = f"mixed{seed}"
        image(name, [".org 0", "10", ".org 10"] + code)
        (BUILD / (name + ".asm")).write_text("\n".join([".org 0", "10", ".org 10"] + code))
        expected = " ".join(map(str, regs))
        print(f"start_case {name} 0\nrun 5 us", file=script)
        print(f"verify {name} {{{expected}}} {flags} {regs[0]} -1 0 {len(code)}", file=script)
        for i, value in enumerate(data):
            print(f"memory {0x500+i} {value}", file=script)


def main():
    check_assembler()
    BUILD.mkdir(exist_ok=True)
    for path in (ROOT / "tests/programs").rglob("*.asm"):
        image(path.stem, path.read_text().splitlines())
    with (BUILD / "generated.tcl").open("w") as script:
        generated_tests(script)
    vsim = os.environ.get("VSIM") or shutil.which("vsim")
    if not vsim:
        vsim = Path(os.environ.get("LOCALAPPDATA", "")) / "ArchModelSim/win32aloem/vsim.exe"
    result = subprocess.run([str(vsim), "-c", "-do", "do ../do/integration.do"],
                            cwd=BUILD, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, errors="replace", timeout=180)
    (BUILD / "regression.log").write_text(result.stdout, encoding="utf8")
    for line in result.stdout.splitlines():
        if "PASS " in line or "** Warning" in line:
            print(line)
    if result.returncode or "PASS integrated regression" not in result.stdout:
        sys.exit("\n".join(result.stdout.splitlines()[-20:]))


if __name__ == "__main__":
    main()
