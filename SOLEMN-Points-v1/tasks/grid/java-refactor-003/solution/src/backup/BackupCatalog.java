package backup;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Rotating catalog of backups. Older entries are dropped once the configured
 * {@link RetentionPolicy} says they are no longer needed.
 *
 * @param <T> type of the stored backup payload
 */
public class BackupCatalog<T> {

    /** Labels longer than this are truncated when they are stored. */
    private static final int MAX_LABEL_LENGTH = 64;

    private final List<T> payloads = new ArrayList<>();
    private final List<String> labels = new ArrayList<>();
    private final RetentionPolicy policy;

    public BackupCatalog(RetentionPolicy policy) {
        if (policy == null) {
            throw new IllegalArgumentException("policy required");
        }
        this.policy = policy;
    }

    public void add(T payload, String label) {
        if (label == null || label.isEmpty()) {
            throw new IllegalArgumentException("label required");
        }
        payloads.add(payload);
        labels.add(truncate(label));
        rotate();
    }

    public T get(int index) {
        return payloads.get(index);
    }

    public String labelOf(int index) {
        return labels.get(index);
    }

    public int size() {
        return payloads.size();
    }

    public List<T> payloads() {
        return Collections.unmodifiableList(copyOf(payloads));
    }

    public List<String> labels() {
        return Collections.unmodifiableList(copyOf(labels));
    }

    public T newest() {
        return payloads.isEmpty() ? null : payloads.get(payloads.size() - 1);
    }

    public T oldest() {
        return payloads.isEmpty() ? null : payloads.get(0);
    }

    public void clear() {
        payloads.clear();
        labels.clear();
    }

    private void rotate() {
        int drop = payloads.size() - policy.retainCount(payloads.size());
        for (int i = 0; i < drop; i++) {
            payloads.remove(0);
            labels.remove(0);
        }
    }

    private static String truncate(String label) {
        return label.length() <= MAX_LABEL_LENGTH
                ? label
                : label.substring(0, MAX_LABEL_LENGTH);
    }

    private static <E> List<E> copyOf(List<E> source) {
        List<E> copy = new ArrayList<>(source.size());
        for (E element : source) {
            copy.add(element);
        }
        return copy;
    }
}
