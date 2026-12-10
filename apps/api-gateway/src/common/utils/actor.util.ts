export interface AuthUserPayload {
  sub?: string;
  email?: string;
  fullname?: string;
  role?: string;
}

export function resolveActorName(user?: AuthUserPayload | null): string {
  if (!user) return 'Quản trị viên';
  const name = (user.fullname || '').trim();
  const role = (user.role || '').trim();
  if (name && role) {
    if (name.toLowerCase() === role.toLowerCase()) return name;
    return `${name} (${role})`;
  }
  if (name) return name;
  if (user.email) return user.email;
  return 'Quản trị viên';
}
