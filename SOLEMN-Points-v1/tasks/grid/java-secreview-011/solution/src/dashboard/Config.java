package dashboard;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

public final class Config {
    private static final String TOKEN_PROPERTY = "dashboard.admin.token";

    private Config() {
    }

    public static String adminToken() {
        String token = System.getProperty(TOKEN_PROPERTY);
        if (token == null || token.isEmpty()) {
            token = System.getenv("DASHBOARD_ADMIN_TOKEN");
        }
        if (token == null || token.isEmpty()) {
            return null;
        }
        return token;
    }

    public static boolean isAdmin(String supplied) {
        String expected = adminToken();
        if (expected == null || supplied == null) {
            return false;
        }
        return MessageDigest.isEqual(
                expected.getBytes(StandardCharsets.UTF_8),
                supplied.getBytes(StandardCharsets.UTF_8));
    }
}
