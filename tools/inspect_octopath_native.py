"""Read-only PE/reflection inspection using pefile and Capstone (offline tools).

Install these two packages in a tool venv outside the game project. Output must
be new and outside the repository; assembly is not reconstructed C++ source.
"""

import argparse
import bisect
import hashlib
import json
from pathlib import Path
import re
import struct

import capstone
import pefile


ROOT = Path(__file__).resolve().parents[1]


def inspect(source, output, functions, bindings):
    raw = source.read_bytes()
    pe = pefile.PE(data=raw, fast_load=True)
    if pe.FILE_HEADER.Machine != 0x8664:
        raise ValueError("Expected an x86-64 PE image")
    base = pe.OPTIONAL_HEADER.ImageBase
    executable = [s for s in pe.sections if s.Characteristics & 0x20000000]

    def is_code(address):
        return any(base + s.VirtualAddress <= address < base + s.VirtualAddress + s.Misc_VirtualSize for s in executable)

    exception = pe.OPTIONAL_HEADER.DATA_DIRECTORY[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_EXCEPTION"]]
    bounds = sorted(struct.iter_unpack("<III", pe.get_data(exception.VirtualAddress, exception.Size)))
    starts = [entry[0] for entry in bounds]
    decoder = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
    decoder.detail = True
    candidates = {}
    for name in bindings:
        records = []
        for match in re.finditer(re.escape(name.encode("ascii") + b"\0"), raw):
            string_va = base + pe.get_rva_from_offset(match.start())
            for ref in re.finditer(re.escape(struct.pack("<Q", string_va)), raw):
                if ref.start() + 16 > len(raw):
                    continue
                target = struct.unpack_from("<Q", raw, ref.start() + 8)[0]
                if is_code(target):
                    records.append({"string_va": hex(string_va), "table_file_offset": hex(ref.start()),
                                    "target": hex(target), "classification": "candidate; may be metadata constructor rather than native execution"})
        candidates[name] = records
    output.mkdir(parents=True)
    reports = []
    for label, address in functions:
        if not is_code(address):
            raise ValueError("Address is outside executable sections: " + hex(address))
        index = bisect.bisect_right(starts, address - base) - 1
        bound = bounds[index] if index >= 0 else None
        exact = bound is not None and bound[0] == address - base
        if exact:
            length = bound[1] - bound[0]
            boundary = "PE exception directory"
        else:
            section = next(s for s in executable if base + s.VirtualAddress <= address < base + s.VirtualAddress + s.Misc_VirtualSize)
            section_remaining = min(section.Misc_VirtualSize, section.SizeOfRawData) - (address - base - section.VirtualAddress)
            if section_remaining <= 0:
                raise ValueError("Address has no file-backed executable bytes: " + hex(address))
            length = min(4096, section_remaining)
            if bound is not None and address - base < bound[1]:
                length = min(length, bound[1] - (address - base))
            elif index + 1 < len(bounds):
                length = min(length, bounds[index + 1][0] - (address - base))
            boundary = "leaf/candidate; stop at first ret or unconditional jump, maximum 4096 bytes"
        instructions = []
        calls = []
        consumed = 0
        for instruction in decoder.disasm(pe.get_data(address - base, length), address):
            instructions.append(f"{instruction.address:016x}: {instruction.mnemonic} {instruction.op_str}")
            consumed += instruction.size
            if instruction.mnemonic == "call" and instruction.operands and instruction.operands[0].type == capstone.x86.X86_OP_IMM:
                calls.append(hex(instruction.operands[0].imm))
            if not exact and instruction.mnemonic in {"ret", "jmp", "int3"}:
                break
        (output / (label + ".asm")).write_text("; Read-only assembly listing; names supplied by analyst, not recovered symbols.\n" + "\n".join(instructions) + "\n")
        reports.append({"label": label, "va": hex(address), "rva": hex(address - base), "boundary": boundary,
                        "instructions": len(instructions), "bytes": consumed, "direct_calls": calls,
                        "covers_exception_range": exact and consumed == length})
    report = {"source_name": source.name, "source_sha256": hashlib.sha256(raw).hexdigest(),
              "image_base": hex(base), "symbol_count": pe.FILE_HEADER.NumberOfSymbols,
              "sections": [{"name": s.Name.rstrip(b"\0").decode("ascii"), "rva": hex(s.VirtualAddress),
                            "virtual_size": s.Misc_VirtualSize} for s in pe.sections],
              "bindings": candidates, "functions": reports,
              "limits": "Static disassembly. Candidate bindings need verification; no C++ types, no automatic semantic recovery, no executable patching."}
    (output / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    print(f"Wrote {len(reports)} function listings and {sum(len(v) for v in candidates.values())} candidate bindings: {output}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--function", action="append", default=[], metavar="LABEL=VA")
    parser.add_argument("--binding", action="append", default=[], metavar="NAME")
    args = parser.parse_args()
    output = args.output.resolve()
    if output.exists() or output.is_relative_to(ROOT):
        parser.error("Choose a new output directory outside the repository")
    functions = []
    for item in args.function:
        label, value = item.split("=", 1)
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", label) or label in {x[0] for x in functions}:
            parser.error("Function labels must be unique file-safe identifiers")
        functions.append((label, int(value, 0)))
    inspect(args.source.resolve(strict=True), output, functions, args.binding)
