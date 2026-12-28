package pipeline;

public class CsvCodec implements RecordMapper {

    @Override
    public CsvRecord fromCsv(String line) {
        String[] parts = line.split(",", -1);
        if (parts.length != 3) {
            throw new IllegalArgumentException("expected 3 columns but got " + parts.length);
        }
        return new CsvRecord(parts[0].trim(), parts[1].trim(), parts[2].trim());
    }

    @Override
    public String toCsv(CsvRecord record) {
        return record.id() + "," + record.name() + "," + record.email();
    }
}
