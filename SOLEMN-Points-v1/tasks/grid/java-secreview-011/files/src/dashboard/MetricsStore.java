package dashboard;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class MetricsStore {
    private final Map<String, List<Double>> samples = new LinkedHashMap<>();

    public void record(String metric, double value) {
        samples.computeIfAbsent(metric, key -> new ArrayList<>()).add(value);
    }

    public List<String> metricNames() {
        return new ArrayList<>(samples.keySet());
    }

    public double average(String metric) {
        List<Double> values = samples.get(metric);
        if (values == null || values.isEmpty()) {
            return 0.0;
        }
        double sum = 0.0;
        for (double value : values) {
            sum += value;
        }
        return sum / values.size();
    }

    public double max(String metric) {
        List<Double> values = samples.get(metric);
        if (values == null || values.isEmpty()) {
            return 0.0;
        }
        double best = Double.NEGATIVE_INFINITY;
        for (double value : values) {
            if (value > best) {
                best = value;
            }
        }
        return best;
    }
}
