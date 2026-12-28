#!/bin/bash
cd /work
#!/usr/bin/env bash
set -u
cd /work
rm -rf out
mkdir -p out
cat > Test.java <<'JAVA_EOF'
import backup.BackupCatalog;
import backup.CountBasedPolicy;

import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.lang.reflect.TypeVariable;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;
import java.util.List;

public class Test {

    private static int failures = 0;

    private static void check(boolean condition, String message) {
        if (!condition) {
            failures++;
            System.out.println("FAIL: " + message);
        }
    }

    public static void main(String[] args) throws Exception {
        behaviour();
        structure();
        if (failures > 0) {
            System.out.println(failures + " check(s) failed");
            System.exit(1);
        }
        System.out.println("all checks passed");
    }

    private static void behaviour() {
        BackupCatalog<String> catalog = new BackupCatalog<>(new CountBasedPolicy(3));
        catalog.add("a", "daily");
        catalog.add("b", "daily");
        catalog.add("c", "weekly");
        catalog.add("d", "weekly");

        check(catalog.size() == 3, "rotation keeps at most 3 entries");
        check(catalog.get(0).equals("b"), "oldest surviving payload");
        check(catalog.get(2).equals("d"), "newest payload");
        check(catalog.oldest().equals("b"), "oldest()");
        check(catalog.newest().equals("d"), "newest()");
        check(catalog.labelOf(0).equals("daily"), "labels rotate with payloads");
        check(catalog.labelOf(2).equals("weekly"), "labels rotate with payloads (2)");
        check(catalog.payloads().equals(Arrays.asList("b", "c", "d")), "payloads() content");
        check(catalog.labels().equals(Arrays.asList("daily", "weekly", "weekly")), "labels() content");

        try {
            catalog.payloads().add("x");
            check(false, "payloads() must be unmodifiable");
        } catch (UnsupportedOperationException expected) {
        }
        try {
            catalog.labels().add("x");
            check(false, "labels() must be unmodifiable");
        } catch (UnsupportedOperationException expected) {
        }

        List<String> snapshot = catalog.payloads();
        catalog.add("e", "monthly");
        check(snapshot.size() == 3, "payloads() returns a snapshot copy");

        BackupCatalog<Integer> numbers = new BackupCatalog<>(new CountBasedPolicy(2));
        String longLabel = "L".repeat(100);
        numbers.add(1, longLabel);
        check(numbers.labelOf(0).length() == 64, "long labels are truncated to 64 chars");
        check(numbers.labelOf(0).equals("L".repeat(64)), "truncation keeps the prefix");
        check(numbers.get(0) == 1, "integer payload round-trips");

        BackupCatalog<String> empty = new BackupCatalog<>(new CountBasedPolicy(1));
        check(empty.newest() == null, "newest() on empty catalog");
        check(empty.oldest() == null, "oldest() on empty catalog");
        empty.add("only", "x");
        check(empty.newest().equals("only") && empty.oldest().equals("only"), "single entry");
        empty.clear();
        check(empty.size() == 0, "clear() empties the catalog");

        try {
            empty.add("x", "");
            check(false, "empty label must be rejected");
        } catch (IllegalArgumentException expected) {
        }
        try {
            empty.add("x", null);
            check(false, "null label must be rejected");
        } catch (IllegalArgumentException expected) {
        }
    }

    private static void structure() throws Exception {
        Class<?> catalogClass = Class.forName("backup.BackupCatalog");

        TypeVariable<?>[] typeParameters = catalogClass.getTypeParameters();
        check(typeParameters.length == 1, "BackupCatalog must declare exactly one type parameter");
        if (typeParameters.length == 1) {
            check(typeParameters[0].getName().equals("T"), "type parameter should be named T");
        }

        Method get = catalogClass.getMethod("get", int.class);
        check(get.getGenericReturnType() instanceof TypeVariable, "get(int) must return the type parameter");

        Method add = catalogClass.getMethod("add", Object.class, String.class);
        check(add.getGenericParameterTypes()[0] instanceof TypeVariable, "add(...) must take the type parameter");

        Method newest = catalogClass.getMethod("newest");
        check(newest.getGenericReturnType() instanceof TypeVariable, "newest() must return the type parameter");

        Method oldest = catalogClass.getMethod("oldest");
        check(oldest.getGenericReturnType() instanceof TypeVariable, "oldest() must return the type parameter");

        Method payloads = catalogClass.getMethod("payloads");
        check(payloads.getGenericReturnType().getTypeName().startsWith("java.util.List"),
                "payloads() must return a List");

        Method labels = catalogClass.getMethod("labels");
        check(labels.getGenericReturnType().getTypeName().equals("java.util.List<java.lang.String>"),
                "labels() must return List<String>");

        boolean genericCopyHelper = false;
        for (Method m : catalogClass.getDeclaredMethods()) {
            if (Modifier.isStatic(m.getModifiers())
                    && m.getTypeParameters().length == 1
                    && m.getReturnType() == List.class
                    && m.getParameterCount() == 1) {
                genericCopyHelper = true;
            }
        }
        check(genericCopyHelper, "a private generic copy helper must back payloads() and labels()");

        Method rotate = catalogClass.getDeclaredMethod("rotate");
        check(Modifier.isPrivate(rotate.getModifiers()) && rotate.getReturnType() == void.class,
                "rotation logic must live in a private rotate() method");

        Field maxLabel = catalogClass.getDeclaredField("MAX_LABEL_LENGTH");
        check(Modifier.isPrivate(maxLabel.getModifiers())
                        && Modifier.isStatic(maxLabel.getModifiers())
                        && Modifier.isFinal(maxLabel.getModifiers())
                        && maxLabel.getType() == int.class,
                "MAX_LABEL_LENGTH must be a private static final int");

        String mainSource = Files.readString(Path.of("src/backup/Main.java"));
        check(mainSource.contains("BackupCatalog<String>"), "Main must use a parameterised BackupCatalog");
        check(!mainSource.contains("(String)"), "Main must not cast payloads");
    }
}
JAVA_EOF
if ! javac -d out $(find src -name '*.java') Test.java; then
  echo "compilation failed"
  exit 1
fi
java -cp out Test

