package backup;

/** Decides how many of the most recent backups should be kept. */
public interface RetentionPolicy {

    /**
     * @param total number of entries currently stored
     * @return how many of the newest entries survive rotation
     */
    int retainCount(int total);
}
