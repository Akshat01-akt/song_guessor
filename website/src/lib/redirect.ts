/** Where to go after logging in: only a path on this site (no "//host" or "/\host" tricks). */
export function safeNext(next: string | null): string {
  return next && next.startsWith("/") && !next.startsWith("//") && !next.startsWith("/\\") ? next : "/";
}
