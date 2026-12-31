"""Write a readable VM listing from UAssetAPI --kismet JSON, preserving offsets.

This is a Blueprint disassembly, not recovered C++ or a compilable replacement.
Unknown expressions remain explicit VM operations and are counted in the report.
"""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path


class Listing:
    def __init__(self, document):
        self.imports = document["Imports"]
        self.exports = document["Exports"]
        self.tokens = Counter()
        self.untranslated = Counter()

    def reference(self, index):
        if index == 0:
            return "null"
        return (self.exports[index - 1] if index > 0 else self.imports[-index - 1])["ObjectName"]

    def expression(self, node):
        if isinstance(node, list):
            return ", ".join(self.expression(x) for x in node)
        if not isinstance(node, dict):
            return json.dumps(node, ensure_ascii=False)
        kind = node.get("$type", "").split(".")[-1].split(",")[0]
        if "New" in node:
            return self.expression(node["New"])
        if "Path" in node:
            return ".".join(node["Path"])
        if not kind.startswith("EX_"):
            return "{" + ", ".join(f"{k}: {self.expression(v)}" for k, v in node.items() if k != "$type") + "}"
        self.tokens[kind] += 1
        expr = self.expression
        if kind in {"EX_LocalVariable", "EX_LocalOutVariable", "EX_DefaultVariable", "EX_InstanceVariable"}:
            return ("self." if kind == "EX_InstanceVariable" else "") + expr(node["Variable"])
        if kind in {"EX_CallMath", "EX_FinalFunction", "EX_LocalFinalFunction"}:
            return self.reference(node["StackNode"]) + "(" + expr(node["Parameters"]) + ")"
        if kind in {"EX_LocalVirtualFunction", "EX_VirtualFunction"}:
            return node["VirtualFunctionName"] + "(" + expr(node["Parameters"]) + ")"
        if kind in {"EX_Context", "EX_Context_FailSilent"}:
            return expr(node["ObjectExpression"]) + "." + expr(node["ContextExpression"])
        if kind == "EX_StructMemberContext":
            return expr(node["StructExpression"]) + "." + expr(node["StructMemberExpression"])
        if kind == "EX_Let":
            return expr(node["Variable"]) + " = " + expr(node["Expression"])
        if kind in {"EX_LetBool", "EX_LetObj", "EX_LetWeakObjPtr"}:
            return expr(node["VariableExpression"]) + " = " + expr(node["AssignmentExpression"])
        if kind == "EX_LetValueOnPersistentFrame":
            return "persistent." + expr(node["DestinationProperty"]) + " = " + expr(node["AssignmentExpression"])
        if kind == "EX_ObjectConst":
            return "object<" + self.reference(node["Value"]) + ">"
        if kind in {"EX_FloatConst", "EX_IntConst", "EX_ByteConst", "EX_StringConst", "EX_UnicodeStringConst", "EX_NameConst", "EX_VectorConst", "EX_RotationConst"}:
            return expr(node["Value"])
        if kind in {"EX_True", "EX_False", "EX_Self"}:
            return {"EX_True": "true", "EX_False": "false", "EX_Self": "self"}[kind]
        if kind in {"EX_Nothing", "EX_NoObject"}:
            return "void" if kind == "EX_Nothing" else "null"
        if kind == "EX_IntZero":
            return "0"
        if kind == "EX_IntOne":
            return "1"
        if kind == "EX_Jump":
            return f"goto L_{node['CodeOffset']:04x}"
        if kind == "EX_JumpIfNot":
            return f"if (!{expr(node['BooleanExpression'])}) goto L_{node['CodeOffset']:04x}"
        if kind == "EX_ComputedJump":
            return "goto_offset(" + expr(node["CodeOffsetExpression"]) + ")"
        if kind == "EX_PushExecutionFlow":
            return f"flow_stack.push(L_{node['PushingAddress']:04x})"
        if kind == "EX_PopExecutionFlow":
            return "goto flow_stack.pop()"
        if kind == "EX_PopExecutionFlowIfNot":
            return "if (!" + expr(node["BooleanExpression"]) + ") goto flow_stack.pop()"
        if kind == "EX_Return":
            result = expr(node["ReturnExpression"])
            return "return" if result == "void" else "return " + result
        if kind == "EX_EndOfScript":
            return "end_script"
        if kind == "EX_DynamicCast":
            return "dynamic_cast<" + self.reference(node["ClassPtr"]) + ">(" + expr(node["Target"]) + ")"
        if kind == "EX_PrimitiveCast":
            return str(node["ConversionType"]) + "(" + expr(node["Target"]) + ")"
        if kind == "EX_StructConst":
            return self.reference(node["Struct"]) + "(" + expr(node["Value"]) + ")"
        if kind == "EX_SetArray":
            return expr(node["AssigningProperty"]) + " = [" + expr(node["Elements"]) + "]"
        if kind == "EX_SwitchValue":
            cases = [expr(c["CaseIndexValueTerm"]) + ": " + expr(c["CaseTerm"]) for c in node["Cases"]]
            return "select(" + expr(node["IndexTerm"]) + ", {" + ", ".join(cases) + "}, default=" + expr(node["DefaultTerm"]) + ")"
        self.untranslated[kind] += 1
        return kind + "(" + ", ".join(f"{k}={expr(v)}" for k, v in node.items() if k != "$type") + ")"

    def render(self):
        lines = ["READABLE KISMET VM LISTING — NOT RESTORED C++", "Offsets are verified by UAssetAPI.GetSize against ScriptBytecodeSize.",
                 "flow_stack denotes Kismet's execution-flow stack. Untranslated opcodes are explicit.", ""]
        functions = []
        for export in self.exports:
            if "FunctionExport" not in export["$type"]:
                continue
            code = export.get("ScriptBytecode")
            if code is None:
                functions.append({"name": export["ObjectName"], "status": "raw bytecode; unavailable"})
                continue
            offsets = export.get("BytecodeOffsets")
            if offsets is None or len(offsets) != len(code):
                raise ValueError("Run the UAssetAPI helper with --kismet first")
            functions.append({"name": export["ObjectName"], "status": "decoded", "bytes": export["ScriptBytecodeSize"], "statements": len(code)})
            lines += ["function " + export["ObjectName"] + " {", "  // " + export["FunctionFlags"]]
            for offset, node in zip(offsets, code, strict=True):
                lines.append(f"  L_{offset:04x}: {self.expression(node)};")
            lines += ["}", ""]
        return "\n".join(lines), functions


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path, help="New output directory, preferably outside the repository")
    args = parser.parse_args()
    if args.output.exists():
        parser.error("Choose a new output directory")
    raw = args.source.read_bytes()
    listing = Listing(json.loads(raw))
    text, functions = listing.render()
    args.output.mkdir(parents=True)
    (args.output / "blueprint.kismet.txt").write_text(text + "\n")
    report = {"source": str(args.source.resolve()), "source_sha256": hashlib.sha256(raw).hexdigest(),
              "functions": functions, "opcodes": dict(listing.tokens), "untranslated": dict(listing.untranslated),
              "limits": "VM listing; not restored C++, not compilable source, no native function bodies or variable type recovery"}
    (args.output / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    print(f"Listed {len(functions)} functions; untranslated expressions: {sum(listing.untranslated.values())}")
