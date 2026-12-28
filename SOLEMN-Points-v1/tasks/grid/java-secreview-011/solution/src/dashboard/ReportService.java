package dashboard;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

public class ReportService {
    private final Path baseDir;

    public ReportService(Path baseDir) {
        this.baseDir = baseDir.toAbsolutePath().normalize();
    }

    public String readReport(String name) throws IOException {
        if (name == null) {
            throw new IOException("report name is required");
        }
        Path report = baseDir.resolve(name).normalize();
        if (!report.startsWith(baseDir)) {
            throw new IOException("report path escapes the report directory: " + name);
        }
        return new String(Files.readAllBytes(report), StandardCharsets.UTF_8);
    }
}
