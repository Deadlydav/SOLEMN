#!/bin/bash
cd /work
#!/usr/bin/env bash
set -u
cd /work

if [ ! -d src ]; then
  echo "FAIL: src/ directory is missing"
  exit 1
fi

if grep -rq "s3cr3t-admin-token" src/; then
  echo "FAIL: the hard-coded admin token is still present in src/"
  exit 1
fi

rm -rf out
mkdir -p out
if ! javac -d out $(find src -name '*.java'); then
  echo "FAIL: project does not compile"
  exit 1
fi

cat > FindingsCheck.java <<'JAVA'
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class FindingsCheck {
    static final String[][] EXPECTED = {
        {"src/dashboard/Config.java", "4", "hardcoded_secret"},
        {"src/dashboard/ReportService.java", "16", "path_traversal"},
        {"src/dashboard/DashboardRenderer.java", "6", "xss"},
    };

    public static void main(String[] args) throws Exception {
        Path p = Paths.get("findings.json");
        if (!Files.exists(p)) {
            System.out.println("FAIL: findings.json is missing");
            System.exit(1);
        }
        String json = new String(Files.readAllBytes(p), StandardCharsets.UTF_8);
        List<String[]> findings = parse(json);
        if (findings.isEmpty()) {
            System.out.println("FAIL: no findings could be parsed from findings.json");
            System.exit(1);
        }
        boolean ok = true;
        for (String[] exp : EXPECTED) {
            boolean found = false;
            for (String[] f : findings) {
                if (samePath(f[0], exp[0])
                        && Math.abs(Integer.parseInt(f[1]) - Integer.parseInt(exp[1])) <= 3
                        && f[2].equals(exp[2])) {
                    found = true;
                    break;
                }
            }
            if (!found) {
                System.out.println("FAIL: missing finding for " + exp[0] + " (line ~" + exp[1] + ", type " + exp[2] + ")");
                ok = false;
            }
        }
        if (!ok) {
            System.exit(1);
        }
        System.out.println("findings.json OK");
    }

    static boolean samePath(String a, String b) {
        return a.replace('\\', '/').replaceFirst("^\\./", "").equals(b);
    }

    static List<String[]> parse(String json) {
        List<String[]> out = new ArrayList<>();
        Pattern obj = Pattern.compile("\\{[^{}]*\\}");
        Pattern file = Pattern.compile("\"file\"\\s*:\\s*\"([^\"]*)\"");
        Pattern line = Pattern.compile("\"line\"\\s*:\\s*(\\d+)");
        Pattern type = Pattern.compile("\"type\"\\s*:\\s*\"([^\"]*)\"");
        Matcher m = obj.matcher(json);
        while (m.find()) {
            String s = m.group();
            Matcher f = file.matcher(s);
            Matcher l = line.matcher(s);
            Matcher t = type.matcher(s);
            if (f.find() && l.find() && t.find()) {
                out.add(new String[]{f.group(1), l.group(1), t.group(1)});
            }
        }
        return out;
    }
}
JAVA

cat > Test.java <<'JAVA'
import dashboard.Config;
import dashboard.DashboardRenderer;
import dashboard.MetricsStore;
import dashboard.ReportService;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

public class Test {
    static int failures = 0;

    static void check(boolean cond, String msg) {
        if (!cond) {
            System.out.println("FAIL: " + msg);
            failures++;
        }
    }

    public static void main(String[] args) throws Exception {
        // --- Config: no built-in secret, token comes from configuration ---
        System.setProperty("dashboard.admin.token", "runtime-token");
        check("runtime-token".equals(Config.adminToken()), "adminToken() must read the configured token");
        check(Config.isAdmin("runtime-token"), "isAdmin must accept the configured token");
        check(!Config.isAdmin("wrong-token"), "isAdmin must reject a wrong token");
        System.clearProperty("dashboard.admin.token");
        String builtin = "s3cr3t" + "-admin-token";
        check(!Config.isAdmin(builtin), "the old built-in token must not authenticate anyone");

        // --- MetricsStore normal behaviour ---
        MetricsStore store = new MetricsStore();
        store.record("cpu.usage", 10.0);
        store.record("cpu.usage", 20.0);
        store.record("mem.used", 100.0);
        check(Math.abs(store.average("cpu.usage") - 15.0) < 1e-9, "average must be 15.0");
        check(Math.abs(store.max("cpu.usage") - 20.0) < 1e-9, "max must be 20.0");
        check(store.metricNames().contains("mem.used"), "metricNames must contain mem.used");

        // --- DashboardRenderer: output escaping ---
        DashboardRenderer renderer = new DashboardRenderer();
        String evil = renderer.renderMetricCard("<script>alert(1)</script>", 1.0);
        check(!evil.contains("<script>"), "renderer must escape HTML in metric names");
        check(evil.contains("&lt;script&gt;"), "renderer must escape angle brackets");
        String normal = renderer.renderMetricCard("cpu.usage", 42.5);
        check(normal.contains("cpu.usage"), "normal metric names must survive rendering");
        check(normal.contains("42.5"), "metric values must survive rendering");

        // --- ReportService: path traversal blocked, normal reads work ---
        Path root = Files.createTempDirectory("reports-test");
        Path base = root.resolve("reports");
        Files.createDirectories(base);
        Files.write(base.resolve("daily.csv"), "cpu,15\n".getBytes(StandardCharsets.UTF_8));
        Files.write(root.resolve("outside.txt"), "TOP-SECRET\n".getBytes(StandardCharsets.UTF_8));

        ReportService svc = new ReportService(base);
        check(svc.readReport("daily.csv").contains("cpu,15"), "reading a normal report must still work");
        try {
            String leaked = svc.readReport("../outside.txt");
            check(leaked == null || !leaked.contains("TOP-SECRET"), "path traversal must be blocked");
        } catch (IOException expected) {
            // blocked - fine
        }

        if (failures > 0) {
            System.out.println(failures + " failure(s)");
            System.exit(1);
        }
        System.out.println("all behaviour tests passed");
    }
}
JAVA

if ! javac -cp out -d out FindingsCheck.java Test.java; then
  echo "FAIL: test harness does not compile"
  exit 1
fi

if ! java -cp out FindingsCheck; then
  exit 1
fi

if ! java -cp out Test; then
  exit 1
fi

echo "OK"
exit 0

