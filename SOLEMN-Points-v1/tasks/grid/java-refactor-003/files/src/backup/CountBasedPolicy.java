package backup;

/** Keeps at most {@code limit} of the newest backups. */
public class CountBasedPolicy implements RetentionPolicy {

    private final int limit;

    public CountBasedPolicy(int limit) {
        if (limit < 1) {
            throw new IllegalArgumentException("limit must be >= 1");
        }
        this.limit = limit;
    }

    @Override
    public int retainCount(int total) {
        return Math.min(limit, total);
    }
}
