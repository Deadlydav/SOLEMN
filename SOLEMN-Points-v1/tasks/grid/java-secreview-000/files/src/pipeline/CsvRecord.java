package pipeline;

/** One row of the CSV import/export pipeline. */
public record CsvRecord(String id, String name, String email) {
    public CsvRecord {
        if (id == null || id.isBlank()) {
            throw new IllegalArgumentException("id is required");
        }
    }
}
