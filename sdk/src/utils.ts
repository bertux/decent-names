/**
 * Check if a string is a .avax name.
 */
export function isAvax(value: string): boolean {
  if (!value || typeof value !== 'string') return false
  return value.toLowerCase().endsWith('.avax')
}

/**
 * Check if a string is a valid Avalanche address.
 */
export function isAddress(value: string): boolean {
  return /^0x[a-fA-F0-9]{40}$/.test(value)
}

/**
 * Normalize a .avax name: lowercase, trim, ensure .avax suffix.
 * Returns the full name with .avax suffix.
 */
export function normalizeName(name: string): string {
  let normalized = name.toLowerCase().trim()
  if (!normalized.endsWith('.avax')) {
    normalized += '.avax'
  }
  return normalized
}

/**
 * Extract the label from a .avax name.
 * e.g. "alice.avax" → "alice"
 */
export function parseLabel(name: string): string {
  const normalized = name.toLowerCase().trim()
  if (normalized.endsWith('.avax')) {
    return normalized.slice(0, -5)
  }
  return normalized
}
