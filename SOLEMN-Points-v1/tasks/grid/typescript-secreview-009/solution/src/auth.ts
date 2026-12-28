export function adminToken(): string | undefined {
  return process.env.ADMIN_TOKEN;
}

export type Role = "viewer" | "admin";

export interface Principal {
  name: string;
  role: Role;
}

export function authenticate(header: string | undefined): Principal | null {
  if (!header) return null;
  const token = header.replace(/^Bearer\s+/i, "").trim();
  if (!token) return null;
  const expected = adminToken();
  if (expected && token === expected) {
    return { name: "root", role: "admin" };
  }
  if (token.startsWith("viewer-") && token.length > 7) {
    return { name: token.slice(7), role: "viewer" };
  }
  return null;
}
