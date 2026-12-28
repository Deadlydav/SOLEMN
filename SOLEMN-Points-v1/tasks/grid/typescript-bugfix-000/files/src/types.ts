export type UserId = string;
export type GroupId = string;
export type Role = "admin" | "member" | "guest";

export interface User {
  id: UserId;
  name: string;
  role: Role;
  groups: GroupId[];
}

export interface Group {
  id: GroupId;
  name: string;
  members: UserId[];
}
