package dashboard;

public class DashboardRenderer {

    public String renderMetricCard(String metricName, double value) {
        return "<div class=\"card\"><h2>" + metricName + "</h2><p>" + value + "</p></div>";
    }
}
