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
    private static final String SIGNING_KEY = "csv-pipeline-signing-key-2024";

    private final RecordMapper mapper;

    public ExportService(RecordMapper mapper) {
        this.mapper = mapper;
    }

    /** Writes the records to EXPORT_DIR/fileName and returns the created path. */
    public Path export(String fileName, List<CsvRecord> records) throws IOException {
        Path target = Paths.get(EXPORT_DIR, fileName);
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
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(SIGNING_KEY.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        return HexFormat.of().formatHex(mac.doFinal(content.getBytes(StandardCharsets.UTF_8)));
    }
}
