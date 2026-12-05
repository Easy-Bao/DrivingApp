export function configuredHttpsUrl(value: unknown): URL | undefined {
  if (typeof value !== 'string') return
  try {
    const url = new URL(value.trim())
    if (url.protocol === 'https:' && !url.username && !url.password) return url
  } catch {
    return
  }
}
