package dashboard;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

public class ReportService {
    private final Path baseDir;

    public ReportService(Path baseDir) {
        this.baseDir = baseDir;
    }

    public String readReport(String name) throws IOException {
        Path report = baseDir.resolve(name);
        return new String(Files.readAllBytes(report), StandardCharsets.UTF_8);
    }
}
