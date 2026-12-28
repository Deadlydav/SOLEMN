#!/bin/bash
cd /work
set -u
cd /work

rm -rf out
mkdir -p out
if ! javac -d out src/notes/*.java; then
  echo "COMPILE FAILED"
  exit 1
fi

cat > out/Test.java <<'JAVA'
import notes.NoteService;

public class Test {
    static int failures = 0;

    static void eq(String actual, String expected, String msg) {
        if (!expected.equals(actual)) {
            System.out.println("FAIL " + msg + ": expected <" + expected + "> got <" + actual + ">");
            failures++;
        }
    }

    public static void main(String[] args) {
        NoteService s = new NoteService();
        eq(s.handle("GET", "/notes", null), "200 OK ", "empty list");
        eq(s.handle("POST", "/notes", "Buy milk|2 litres"), "201 Created n1", "create 1");
        eq(s.handle("POST", "/notes", "Call mom|today"), "201 Created n2", "create 2");
        eq(s.handle("GET", "/notes", null), "200 OK n1,n2", "list ids");
        eq(s.handle("GET", "/notes/n1", null), "200 OK Buy milk|2 litres|false", "fetch 1");
        eq(s.handle("GET", "/notes/n9", null), "404 Not Found", "fetch missing");
        eq(s.handle("GET", "/nope", null), "404 Not Found", "bad path");
        eq(s.handle("PUT", "/notes/n1", "Buy oat milk|"), "200 OK", "update");
        eq(s.handle("GET", "/notes/n1", null), "200 OK Buy oat milk|2 litres|false", "after update");
        eq(s.handle("PUT", "/notes/n9", "x|y"), "404 Not Found", "update missing");
        eq(s.handle("DELETE", "/notes/n2", null), "204 No Content", "delete");
        eq(s.handle("GET", "/notes/n2", null), "404 Not Found", "after delete");
        eq(s.handle("DELETE", "/notes/n9", null), "404 Not Found", "delete missing");
        eq(s.handle("POST", "/notes", ""), "400 Bad Request", "empty body");
        eq(s.handle("POST", "/notes", "onlytitle"), "400 Bad Request", "missing separator");
        eq(s.handle("POST", "/notes", "|x"), "400 Bad Request", "empty title");
        eq(s.handle("POST", "/other", "a|b"), "404 Not Found", "bad post path");
        eq(s.handle("PUT", "/notes/n1", ""), "400 Bad Request", "empty put body");
        eq(s.handle("PATCH", "/notes", null), "405 Method Not Allowed", "bad method");
        if (failures > 0) {
            System.out.println(failures + " FAILURES");
            System.exit(1);
        }
        System.out.println("BEHAVIOUR OK");
    }
}
JAVA

if ! javac -cp out -d out out/Test.java; then
  echo "TEST COMPILE FAILED"
  exit 1
fi

if ! java -cp out Test; then
  echo "BEHAVIOUR TESTS FAILED"
  exit 1
fi

grep -q "Optional<Note>" src/notes/NoteRepository.java || { echo "NoteRepository does not expose an Optional<Note> lookup"; exit 1; }
if grep -q "public Note get(" src/notes/NoteRepository.java; then
  echo "null-returning get() still present in NoteRepository"
  exit 1
fi
if grep -q "repo\.get(" src/notes/NoteService.java; then
  echo "NoteService still calls the null-returning repo.get()"
  exit 1
fi
grep -q "Optional" src/notes/NoteService.java || { echo "NoteService does not use Optional"; exit 1; }

LEN=$(awk '
/^[[:space:]]*public String handle\(/ { start=NR; depth=0; inmethod=1 }
inmethod {
  line=$0
  o=gsub(/\{/, "{", line)
  c=gsub(/\}/, "}", line)
  depth += o - c
  if (depth == 0 && NR > start) { print NR - start + 1; exit }
}' src/notes/NoteService.java)

if [ -z "$LEN" ]; then
  echo "could not locate handle() method"
  exit 1
fi
if [ "$LEN" -gt 20 ]; then
  echo "handle() is still too long: $LEN lines"
  exit 1
fi

echo "ALL CHECKS PASSED"
exit 0

