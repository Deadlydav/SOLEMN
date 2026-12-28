export interface Session {
  user: string;
  role: "pilot" | "admin";
}

export function verifySession(token: string): Session | null {
  const parts = token.split(".");
  if (parts.length !== 3 || parts[0] !== "drone") return null;
  const [, user, role] = parts;
  if (!user || (role !== "pilot" && role !== "admin")) return null;
  return { user, role };
}

export function mayReassign(session: Session): boolean {
  return session.role === "admin";
}
