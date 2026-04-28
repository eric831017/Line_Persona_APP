/**
 * Deterministic short slug for a persona, based on the friend's display name.
 * The iOS client uses this as the directory key (matches the `friends/<slug>/`
 * convention from the line-skill repo). Falls back to a random suffix when the
 * name is empty or only whitespace.
 */
export function makeSlug(friendName: string): string {
  const normalized = friendName
    .normalize("NFKD")
    .toLowerCase()
    .replace(/[^a-z0-9一-鿿]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 32);

  const suffix = Math.random().toString(36).slice(2, 6);
  return normalized ? `${normalized}-${suffix}` : `friend-${suffix}`;
}
