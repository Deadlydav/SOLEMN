package pipeline;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.HexFormat;
import java.util.List;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

public class ExportService {
    private static final String EXPORT_DIR = "exports";
    private static final String SIGNING_KEY_ENV = "CSV_SIGNING_KEY";

    private final RecordMapper mapper;

    public ExportService(RecordMapper mapper) {
        this.mapper = mapper;
    }

    /** Writes the records to EXPORT_DIR/fileName and returns the created path. */
    public Path export(String fileName, List<CsvRecord> records) throws IOException {
        Path base = Paths.get(EXPORT_DIR).toAbsolutePath().normalize();
        Path target = base.resolve(fileName).normalize();
        if (!target.startsWith(base)) {
            throw new IOException("refusing to write outside " + EXPORT_DIR + ": " + fileName);
        }
        Path parent = target.getParent();
        if (parent != null) {
            Files.createDirectories(parent);
        }
        StringBuilder sb = new StringBuilder();
        for (CsvRecord record : records) {
            sb.append(mapper.toCsv(record)).append('\n');
        }
        Files.writeString(target, sb.toString(), StandardCharsets.UTF_8);
        return target;
    }

    /** Returns the hex HMAC-SHA256 of content keyed with the pipeline signing key. */
    public String sign(String content) throws Exception {
        String key = System.getenv(SIGNING_KEY_ENV);
        if (key == null || key.isBlank()) {
            throw new IllegalStateException(SIGNING_KEY_ENV + " is not set");
        }
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(key.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        return HexFormat.of().formatHex(mac.doFinal(content.getBytes(StandardCharsets.UTF_8)));
    }
}
