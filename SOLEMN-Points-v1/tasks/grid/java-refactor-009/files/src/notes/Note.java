package notes;

public class Note {
    private final String id;
    private final String title;
    private final String body;
    private final boolean done;

    public Note(String id, String title, String body, boolean done) {
        this.id = id;
        this.title = title;
        this.body = body;
        this.done = done;
    }

    public String getId() { return id; }
    public String getTitle() { return title; }
    public String getBody() { return body; }
    public boolean isDone() { return done; }
}
