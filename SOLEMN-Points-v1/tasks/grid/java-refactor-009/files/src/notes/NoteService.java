package notes;

import java.util.List;

public class NoteService {
    private final NoteRepository repo = new NoteRepository();
    private int counter = 0;

    public String handle(String method, String path, String body) {
        if (method.equals("POST")) {
            if (path.equals("/notes")) {
                if (body == null || body.isEmpty()) {
                    return "400 Bad Request";
                }
                String[] parts = body.split("\\|", -1);
                if (parts.length < 2) {
                    return "400 Bad Request";
                }
                String title = parts[0];
                String text = parts[1];
                if (title.isEmpty()) {
                    return "400 Bad Request";
                }
                counter = counter + 1;
                String id = "n" + counter;
                Note n = new Note(id, title, text, false);
                repo.save(n);
                return "201 Created " + id;
            } else {
                return "404 Not Found";
            }
        } else if (method.equals("GET")) {
            if (path.equals("/notes")) {
                List<Note> all = repo.all();
                StringBuilder sb = new StringBuilder();
                for (int i = 0; i < all.size(); i++) {
                    if (i > 0) {
                        sb.append(",");
                    }
                    sb.append(all.get(i).getId());
                }
                return "200 OK " + sb.toString();
            } else if (path.startsWith("/notes/")) {
                String id = path.substring(7);
                Note n = repo.get(id);
                if (n == null) {
                    return "404 Not Found";
                }
                return "200 OK " + n.getTitle() + "|" + n.getBody() + "|" + n.isDone();
            } else {
                return "404 Not Found";
            }
        } else if (method.equals("PUT")) {
            if (path.startsWith("/notes/")) {
                String id = path.substring(7);
                Note n = repo.get(id);
                if (n == null) {
                    return "404 Not Found";
                }
                if (body == null || body.isEmpty()) {
                    return "400 Bad Request";
                }
                String[] parts = body.split("\\|", -1);
                if (parts.length < 1 || parts[0].isEmpty()) {
                    return "400 Bad Request";
                }
                Note updated = new Note(n.getId(), parts[0], n.getBody(), n.isDone());
                repo.save(updated);
                return "200 OK";
            } else {
                return "404 Not Found";
            }
        } else if (method.equals("DELETE")) {
            if (path.startsWith("/notes/")) {
                String id = path.substring(7);
                Note n = repo.get(id);
                if (n == null) {
                    return "404 Not Found";
                }
                repo.remove(id);
                return "204 No Content";
            } else {
                return "404 Not Found";
            }
        } else {
            return "405 Method Not Allowed";
        }
    }
}
