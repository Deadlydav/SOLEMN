package pipeline;

public class CsvCodec implements RecordMapper {
    private static final String FORMULA_PREFIXES = "=+-@";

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
        return cell(record.id()) + "," + cell(record.name()) + "," + cell(record.email());
    }

    private static String cell(String value) {
        if (value == null || value.isEmpty()) {
            return "";
        }
        if (FORMULA_PREFIXES.indexOf(value.charAt(0)) >= 0) {
            return "'" + value;
        }
        return value;
    }
}
