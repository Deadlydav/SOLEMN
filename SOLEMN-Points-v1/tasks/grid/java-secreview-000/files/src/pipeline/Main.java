package pipeline;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

public class Main {
    public static void main(String[] args) throws Exception {
        if (args.length != 2) {
            System.err.println("usage: Main <input.csv> <export-name>");
            System.exit(2);
        }
        RecordMapper mapper = new CsvCodec();
        List<CsvRecord> records = new ArrayList<>();
        for (String line : Files.readAllLines(Path.of(args[0]))) {
            if (!line.isBlank()) {
                records.add(mapper.fromCsv(line));
            }
        }
        ExportService exporter = new ExportService(mapper);
        Path out = exporter.export(args[1], records);
        System.out.println("exported " + records.size() + " records to " + out);
        System.out.println("signature " + exporter.sign(Files.readString(out)));
    }
}
