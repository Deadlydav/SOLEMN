package notes;

import java.util.ArrayList;
import java.util.List;

public class NoteRepository {
    private final List<Note> notes = new ArrayList<>();

    public void save(Note n) {
        for (int i = 0; i < notes.size(); i++) {
            if (notes.get(i).getId().equals(n.getId())) {
                notes.set(i, n);
                return;
            }
        }
        notes.add(n);
    }

    // Returns null when there is no note with that id.
    public Note get(String id) {
        for (Note n : notes) {
            if (n.getId().equals(id)) {
                return n;
            }
        }
        return null;
    }

    public List<Note> all() {
        return new ArrayList<>(notes);
    }

    public boolean remove(String id) {
        Note n = get(id);
        if (n == null) {
            return false;
        }
        notes.remove(n);
        return true;
    }
}
