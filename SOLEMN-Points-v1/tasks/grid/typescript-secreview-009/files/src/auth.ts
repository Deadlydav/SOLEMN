export const ADMIN_TOKEN = "cfg_admin_9f3a1c7b2e4d5e6f";

export type Role = "viewer" | "admin";

export interface Principal {
  name: string;
  role: Role;
}

export function authenticate(header: string | undefined): Principal | null {
  if (!header) return null;
  const token = header.replace(/^Bearer\s+/i, "").trim();
  if (token === ADMIN_TOKEN) {
    return { name: "root", role: "admin" };
  }
  if (token.startsWith("viewer-") && token.length > 7) {
    return { name: token.slice(7), role: "viewer" };
  }
  return null;
}
