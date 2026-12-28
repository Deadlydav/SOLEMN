#!/bin/bash
cd /work
set -euo pipefail
cd /work

cat > /tmp/CheckFindings.java <<'JAVA'
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class CheckFindings {
    static final char QUOTE = '"';

    record Finding(String file, int line, String type) {}

    public static void main(String[] args) throws Exception {
        String json = Files.readString(Path.of(args[0]));
        List<Finding> findings = new ArrayList<>();
        Matcher m = Pattern.compile("[{][^{}]*[}]").matcher(json);
        while (m.find()) {
            String obj = m.group();
            String file = field(obj, "file");
            String type = field(obj, "type");
            String line = field(obj, "line");
            if (file == null || type == null || line == null) {
                System.out.println("FAIL: malformed finding entry: " + obj);
                System.exit(1);
            }
            findings.add(new Finding(file, Integer.parseInt(line.trim()), type));
        }
        String[][] expected = {
            {"src/pipeline/ExportService.java", "15", "hardcoded_secret"},
            {"src/pipeline/ExportService.java", "25", "path_traversal"},
            {"src/pipeline/CsvCodec.java", "16", "csv_injection"},
        };
        int bad = 0;
        for (String[] e : expected) {
            int want = Integer.parseInt(e[1]);
            boolean found = false;
            for (Finding f : findings) {
                if (f.file().equals(e[0]) && f.type().equals(e[2]) && Math.abs(f.line() - want) <= 3) {
                    found = true;
                    break;
                }
            }
            if (!found) {
                System.out.println("FAIL: missing finding " + Arrays.toString(e));
                bad++;
            }
        }
        if (bad > 0) {
            System.exit(1);
        }
        System.out.println("findings ok");
    }

    static String field(String obj, String name) {
        String key = QUOTE + name + QUOTE;
        int i = obj.indexOf(key);
        if (i < 0) {
            return null;
        }
        int j = obj.indexOf(':', i + key.length());
        if (j < 0) {
            return null;
        }
        String rest = obj.substring(j + 1).trim();
        if (rest.isEmpty()) {
            return null;
        }
        if (rest.charAt(0) == QUOTE) {
            int end = rest.indexOf(QUOTE, 1);
            if (end < 0) {
                return null;
            }
            return rest.substring(1, end);
        }
        int end = 0;
        while (end < rest.length() && (Character.isDigit(rest.charAt(end)) || rest.charAt(end) == '-')) {
            end++;
        }
        return rest.substring(0, end);
    }
}
JAVA

java /tmp/CheckFindings.java findings.json

if grep -rq "csv-pipeline-signing-key-2024" src; then
  echo "FAIL: the hard-coded signing key is still in src/"
  exit 1
fi

rm -rf /tmp/build /tmp/test /tmp/run
mkdir -p /tmp/build /tmp/test /tmp/run
javac -d /tmp/build $(find src -name '*.java')

cat > /tmp/Test.java <<'JAVA'
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HexFormat;
import java.util.List;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import pipeline.CsvCodec;
import pipeline.CsvRecord;
import pipeline.ExportService;

public class Test {
    static int failures = 0;

    static void check(boolean cond, String msg) {
        if (cond) {
            System.out.println("ok: " + msg);
        } else {
            System.out.println("FAIL: " + msg);
            failures++;
        }
    }

    static String hmac(String key, String content) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(key.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        return HexFormat.of().formatHex(mac.doFinal(content.getBytes(StandardCharsets.UTF_8)));
    }

    public static void main(String[] args) throws Exception {
        Path exportDir = Path.of("exports").toAbsolutePath().normalize();
        CsvCodec codec = new CsvCodec();
        List<CsvRecord> records = List.of(new CsvRecord("1", "Alice", "alice@example.com"));
        ExportService service = new ExportService(codec);

        Path out = service.export("out.csv", records);
        check(out.toAbsolutePath().normalize().startsWith(exportDir), "normal export lands inside exports/");
        check(Files.readString(out).trim().equals("1,Alice,alice@example.com"), "normal CSV content is unchanged");

        boolean contained;
        try {
            Path escaped = service.export("../escaped.csv", records);
            contained = escaped.toAbsolutePath().normalize().startsWith(exportDir);
        } catch (Exception e) {
            contained = true;
        }
        check(contained, "path traversal is blocked");
        check(!Files.exists(Path.of("..", "escaped.csv").toAbsolutePath().normalize()), "nothing is written outside exports/");

        List<CsvRecord> hostile = List.of(new CsvRecord("2", "=cmd|' /C calc'!A0", "bob@example.com"));
        Path hostileOut = service.export("hostile.csv", hostile);
        String[] fields = Files.readString(hostileOut).trim().split(",", -1);
        boolean safe = true;
        for (String f : fields) {
            if (!f.isEmpty() && "=+-@".indexOf(f.charAt(0)) >= 0) {
                safe = false;
            }
        }
        check(safe, "spreadsheet formula cells are neutralised");

        String content = "row-1";
        check(hmac("test-key-123", content).equals(service.sign(content)), "signature uses the CSV_SIGNING_KEY value");

        if (failures > 0) {
            System.out.println(failures + " failure(s)");
            System.exit(1);
        }
        System.out.println("all behaviour tests passed");
    }
}
JAVA

javac -cp /tmp/build -d /tmp/test /tmp/Test.java

export CSV_SIGNING_KEY=test-key-123
cd /tmp/run
java -cp /tmp/build:/tmp/test Test

