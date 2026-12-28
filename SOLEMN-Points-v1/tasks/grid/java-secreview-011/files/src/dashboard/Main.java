package dashboard;

import java.nio.file.Paths;

public class Main {
    public static void main(String[] args) throws Exception {
        MetricsStore store = new MetricsStore();
        store.record("cpu.usage", 42.5);
        store.record("cpu.usage", 55.0);
        store.record("mem.used", 1024.0);

        DashboardRenderer renderer = new DashboardRenderer();
        for (String name : store.metricNames()) {
            System.out.println(renderer.renderMetricCard(name, store.average(name)));
        }

        if (args.length > 0) {
            ReportService reports = new ReportService(Paths.get("reports"));
            System.out.println(reports.readReport(args[0]));
        }
    }
}
