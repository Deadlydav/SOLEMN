package notes;

import java.util.List;
import java.util.Optional;

public class NoteService {
    private static final String NOTES_PATH = "/notes";
    private static final String NOTES_PREFIX = "/notes/";
    private static final String FIELD_SEP = "\\|";
    private static final String BAD_REQUEST = "400 Bad Request";
    private static final String NOT_FOUND = "404 Not Found";
    private static final String OK = "200 OK";

    private final NoteRepository repo = new NoteRepository();
    private int counter = 0;

    public String handle(String method, String path, String body) {
        switch (method) {
            case "POST":
                return handlePost(path, body);
            case "GET":
                return handleGet(path);
            case "PUT":
                return handlePut(path, body);
            case "DELETE":
                return handleDelete(path);
            default:
                return "405 Method Not Allowed";
        }
    }

    private String handlePost(String path, String body) {
        if (!NOTES_PATH.equals(path)) {
            return NOT_FOUND;
        }
        Optional<String[]> fields = parseBody(body, 2);
        if (fields.isEmpty() || fields.get()[0].isEmpty()) {
            return BAD_REQUEST;
        }
        counter++;
        String id = "n" + counter;
        repo.save(new Note(id, fields.get()[0], fields.get()[1], false));
        return "201 Created " + id;
    }

    private String handleGet(String path) {
        if (NOTES_PATH.equals(path)) {
            StringBuilder sb = new StringBuilder();
            List<Note> all = repo.all();
            for (int i = 0; i < all.size(); i++) {
                if (i > 0) {
                    sb.append(',');
                }
                sb.append(all.get(i).getId());
            }
            return OK + " " + sb;
        }
        return idFrom(path)
                .flatMap(repo::findById)
                .map(n -> OK + " " + n.getTitle() + "|" + n.getBody() + "|" + n.isDone())
                .orElse(NOT_FOUND);
    }

    private String handlePut(String path, String body) {
        Optional<Note> existing = idFrom(path).flatMap(repo::findById);
        if (existing.isEmpty()) {
            return NOT_FOUND;
        }
        Optional<String[]> fields = parseBody(body, 1);
        if (fields.isEmpty() || fields.get()[0].isEmpty()) {
            return BAD_REQUEST;
        }
        Note n = existing.get();
        repo.save(new Note(n.getId(), fields.get()[0], n.getBody(), n.isDone()));
        return OK;
    }

    private String handleDelete(String path) {
        Optional<Note> existing = idFrom(path).flatMap(repo::findById);
        if (existing.isEmpty()) {
            return NOT_FOUND;
        }
        repo.remove(existing.get().getId());
        return "204 No Content";
    }

    private Optional<String> idFrom(String path) {
        if (path == null || !path.startsWith(NOTES_PREFIX)) {
            return Optional.empty();
        }
        return Optional.of(path.substring(NOTES_PREFIX.length()));
    }

    private Optional<String[]> parseBody(String body, int minFields) {
        if (body == null || body.isEmpty()) {
            return Optional.empty();
        }
        String[] parts = body.split(FIELD_SEP, -1);
        if (parts.length < minFields) {
            return Optional.empty();
        }
        return Optional.of(parts);
    }
}
