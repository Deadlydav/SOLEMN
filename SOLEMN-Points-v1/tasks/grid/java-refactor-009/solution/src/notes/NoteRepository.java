package notes;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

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

    public Optional<Note> findById(String id) {
        if (id == null) {
            return Optional.empty();
        }
        for (Note n : notes) {
            if (n.getId().equals(id)) {
                return Optional.of(n);
            }
        }
        return Optional.empty();
    }

    public List<Note> all() {
        return new ArrayList<>(notes);
    }

    public boolean remove(String id) {
        Optional<Note> n = findById(id);
        if (n.isEmpty()) {
            return false;
        }
        notes.remove(n.get());
        return true;
    }
}
