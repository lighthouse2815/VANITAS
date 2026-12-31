// Ghidra headless script: decompile an explicit, analyst-selected render function list.
// @category VANITAS

import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.program.model.address.Address;
import ghidra.program.model.listing.Function;
import ghidra.program.model.symbol.SourceType;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.HashSet;
import java.util.Set;

public class ExportOctopathFunctions extends GhidraScript {
    @Override
    public void run() throws Exception {
        String[] args = getScriptArgs();
        if (args.length != 2) {
            throw new IllegalArgumentException("Supply LABEL<TAB>VA manifest and a new output directory");
        }
        Path output = Paths.get(args[1]);
        if (Files.exists(output)) {
            throw new IllegalArgumentException("Output already exists; choose a new directory");
        }
        List<String[]> entries = new ArrayList<>();
        Set<String> labels = new HashSet<>();
        for (String line : Files.readAllLines(Paths.get(args[0]), StandardCharsets.UTF_8)) {
            if (line.isBlank() || line.startsWith("#")) continue;
            String[] fields = line.split("\\t", -1);
            if (fields.length != 2 || !fields[0].matches("[A-Za-z][A-Za-z0-9_]*")
                    || !fields[1].matches("(?:0x)?[0-9a-fA-F]+") || !labels.add(fields[0])) {
                throw new IllegalArgumentException("Invalid or duplicate manifest entry");
            }
            entries.add(fields);
        }
        Files.createDirectories(output);
        DecompInterface decompiler = new DecompInterface();
        List<String> status = new ArrayList<>();
        status.add("label\taddress\tstatus");
        try {
            if (!decompiler.openProgram(currentProgram)) {
                throw new IllegalStateException(decompiler.getLastMessage());
            }
            for (String[] fields : entries) {
                monitor.checkCancelled();
                Address address = toAddr(fields[1].replaceFirst("^0x", ""));
                if (!currentProgram.getMemory().contains(address)
                        || !currentProgram.getMemory().getBlock(address).isExecute()) {
                    status.add(fields[0] + "\t" + address + "\taddress outside executable memory");
                    continue;
                }
                disassemble(address);
                Function function = getFunctionAt(address);
                if (function == null) function = createFunction(address, fields[0]);
                if (function == null) {
                    status.add(fields[0] + "\t" + address + "\tfunction creation failed");
                    continue;
                }
                function.setName(fields[0], SourceType.USER_DEFINED);
                DecompileResults result = decompiler.decompileFunction(function, 45, monitor);
                if (!result.decompileCompleted() || result.getDecompiledFunction() == null) {
                    status.add(fields[0] + "\t" + address + "\t" + result.getErrorMessage().replace('\n', ' '));
                    continue;
                }
                String header = "// Decompiled view, not original C++. Types and names may be inferred.\n"
                    + "// Function label supplied by analyst; inspect call sites before assigning semantics.\n";
                Files.writeString(output.resolve(fields[0] + ".c"), header + result.getDecompiledFunction().getC(), StandardCharsets.UTF_8);
                status.add(fields[0] + "\t" + address + "\tdecompiled");
                println("DECOMPILED " + fields[0] + " at " + address);
            }
        } finally {
            decompiler.dispose();
            Files.write(output.resolve("status.tsv"), status, StandardCharsets.UTF_8);
        }
    }
}
