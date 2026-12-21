"""Run from any directory with Python 3.8+ and GHDL on PATH."""
from pathlib import Path
import re
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "assembler"))
import assembler

SOURCES = """
rtl/common/cpu_pkg.vhd
rtl/decode/decoder.vhd
rtl/hazards/data_hazards.vhd
rtl/execute1/alu.vhd
rtl/execute1/datapath.vhd
sim/tb/tb_controls.vhd
sim/tb/tb_hazards.vhd
sim/tb/tb_datapath.vhd
""".split()


def check_assembler():
    package = (ROOT / SOURCES[0]).read_text()
    constants = dict(re.findall(r'constant OP_(\w+)\s*: opcode_t := "([01]+)"', package))
    assert set(constants) == set(assembler.ISA) | {"INTR"}
    for name, (opcode, _, _) in assembler.ISA.items():
        assert int(constants[name], 2) == opcode, name
    assert assembler.assemble([".org FFE", "FFFFFFFF", "SWAP R7,R0"]) == {
        4094: 0xFFFFFFFF, 4095: (10 << 27) | (7 << 24) | (7 << 18)}
    assert assembler.assemble(["INT 0", "INT 1"]) == {0: 25 << 27, 1: (25 << 27) + 1}
    for bad in ["INTR", "INT 2", "INC R8", "CMP R1", "LDM R1,10000", "ADD R0,R1,R2,R3",
                "STD R1,4(R8)", ".org 1000", "NOP\n.org 0\nNOP", ".org FFF\nNOP\nHLT"]:
        try:
            assembler.assemble(bad.splitlines())
        except SystemExit:
            continue
        raise AssertionError(bad)
    print("PASS assembler checks", flush=True)


def run(*args):
    subprocess.run(args, cwd=ROOT, check=True)


def main():
    check_assembler()
    with tempfile.TemporaryDirectory() as folder:
        opts = ["--std=93", "--workdir=" + folder]
        run("ghdl", "-a", *opts, *SOURCES)
        for bench in ("tb_controls", "tb_hazards"):
            run("ghdl", "-r", *opts, bench, "--assert-level=error")
        for case, name in enumerate(["test1", "test2", "directed/datapath"], 1):
            program = ROOT / "tests/programs" / (name + ".asm")
            image = Path(folder) / (program.stem + ".mem")
            run(sys.executable, assembler.__file__, program, "-o", image)
            run("ghdl", "-r", *opts, "tb_datapath", "-gimage_file=" + str(image),
                "-gscenario=" + str(case), "--assert-level=error")


if __name__ == "__main__":
    main()
