package backup;

import java.util.ArrayList;
import java.util.List;

/**
 * Rotating catalog of backups. Older entries are dropped once the configured
 * {@link RetentionPolicy} says they are no longer needed.
 */
public class BackupCatalog {

    private final List<Object> payloads = new ArrayList<>();
    private final List<String> labels = new ArrayList<>();
    private final RetentionPolicy policy;

    public BackupCatalog(RetentionPolicy policy) {
        this.policy = policy;
    }

    public void add(Object payload, String label) {
        if (label == null || label.isEmpty()) {
            throw new IllegalArgumentException("label required");
        }
        if (label.length() > 64) {
            label = label.substring(0, 64);
        }
        payloads.add(payload);
        labels.add(label);
        int drop = payloads.size() - policy.retainCount(payloads.size());
        for (int i = 0; i < drop; i++) {
            payloads.remove(0);
            labels.remove(0);
        }
    }

    public Object get(int index) {
        return payloads.get(index);
    }

    public String labelOf(int index) {
        return labels.get(index);
    }

    public int size() {
        return payloads.size();
    }

    public List<Object> snapshotPayloads() {
        List<Object> copy = new ArrayList<>();
        for (int i = 0; i < payloads.size(); i++) {
            copy.add(payloads.get(i));
        }
        return copy;
    }

    public List<String> snapshotLabels() {
        List<String> copy = new ArrayList<>();
        for (int i = 0; i < labels.size(); i++) {
            copy.add(labels.get(i));
        }
        return copy;
    }

    public Object newest() {
        if (payloads.isEmpty()) {
            return null;
        }
        return payloads.get(payloads.size() - 1);
    }

    public Object oldest() {
        if (payloads.isEmpty()) {
            return null;
        }
        return payloads.get(0);
    }

    public void clear() {
        payloads.clear();
        labels.clear();
    }
}
