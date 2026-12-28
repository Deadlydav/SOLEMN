import { Group, GroupId, Role, User, UserId } from "./types";

export class Directory {
  private users = new Map<UserId, User>();
  private groups = new Map<GroupId, Group>();

  addUser(user: User): void {
    this.users.set(user.id, user);
  }

  addGroup(group: Group): void {
    this.groups.set(group.id, group);
  }

  getUser(id: UserId): User | undefined {
    return this.users.get(id);
  }

  getGroup(id: GroupId): Group | undefined {
    return this.groups.get(id);
  }

  hasRole(id: UserId, role: Role): boolean {
    const user = this.users.get(id);
    if (!user) return false;
    return user.role === role;
  }

  isAdmin(id: UserId): boolean {
    const user = this.users.get(id);
    if (!user) return false;
    return user.role === "admin";
  }

  addUserToGroup(userId: UserId, groupId: GroupId): boolean {
    const user = this.users.get(userId);
    const group = this.groups.get(groupId);
    if (!user || !group) return false;
    if (!group.members.includes(userId)) {
      group.members.push(userId);
    }
    if (!user.groups.includes(groupId)) {
      user.groups.push(groupId);
    }
    return true;
  }

  removeUserFromGroup(userId: UserId, groupId: GroupId): boolean {
    const user = this.users.get(userId);
    const group = this.groups.get(groupId);
    if (!user || !group) return false;
    const idx = group.members.indexOf(userId);
    if (idx < 0) return false;
    group.members.splice(idx, 1);
    const gidx = user.groups.indexOf(groupId);
    if (gidx >= 0) user.groups.splice(gidx, 1);
    return true;
  }

  listMembers(groupId: GroupId): UserId[] {
    const group = this.groups.get(groupId);
    if (!group) return [];
    return group.members.slice();
  }

  getGroupsOfUser(userId: UserId): GroupId[] {
    const user = this.users.get(userId);
    if (!user) return [];
    return user.groups.slice();
  }
}
