package pipeline;

/** Converts between CSV text and {@link CsvRecord} values. */
public interface RecordMapper {
    CsvRecord fromCsv(String line);

    String toCsv(CsvRecord record);
}
