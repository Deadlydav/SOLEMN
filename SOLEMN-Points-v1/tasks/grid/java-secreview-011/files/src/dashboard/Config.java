package dashboard;

public final class Config {
    private static final String DEFAULT_ADMIN_TOKEN = "s3cr3t-admin-token";

    private Config() {
    }

    public static String adminToken() {
        String token = System.getenv("DASHBOARD_ADMIN_TOKEN");
        if (token == null || token.isEmpty()) {
            token = DEFAULT_ADMIN_TOKEN;
        }
        return token;
    }

    public static boolean isAdmin(String supplied) {
        return adminToken().equals(supplied);
    }
}
