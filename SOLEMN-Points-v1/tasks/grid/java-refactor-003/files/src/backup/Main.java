package backup;

public class Main {

    public static void main(String[] args) {
        BackupCatalog catalog = new BackupCatalog(new CountBasedPolicy(3));
        catalog.add("snap-a", "daily");
        catalog.add("snap-b", "daily");
        catalog.add("snap-c", "weekly");
        catalog.add("snap-d", "weekly");

        for (int i = 0; i < catalog.size(); i++) {
            String payload = (String) catalog.get(i);
            System.out.println(catalog.labelOf(i) + " -> " + payload);
        }
        System.out.println("newest: " + catalog.newest());
    }
}
