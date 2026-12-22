import { describe, expect, it } from 'vitest'
import { resolveApiBaseUrl } from './config'

describe('resolveApiBaseUrl', () => {
  it('prefers the runtime config (window.__PHT_CONFIG__) when present', () => {
    expect(resolveApiBaseUrl({ apiBaseUrl: 'https://example.test' }, 'https://vite.test')).toBe(
      'https://example.test',
    )
  })

  it('treats an empty runtime apiBaseUrl as same-origin, not a fallback trigger', () => {
    // "" is a valid, deliberate runtime value (same-origin default) and must not fall through
    // to the Vite env var just because it looks falsy - only *absence* (undefined) should fall
    // through, per the ?? operator used in resolveApiBaseUrl.
    expect(resolveApiBaseUrl({ apiBaseUrl: '' }, 'https://vite.test')).toBe('')
  })

  it('falls back to the Vite build-time env var when no runtime config is present', () => {
    expect(resolveApiBaseUrl(undefined, 'https://vite.test')).toBe('https://vite.test')
  })

  it('defaults to same-origin (empty string) when nothing is configured at all', () => {
    expect(resolveApiBaseUrl(undefined, undefined)).toBe('')
  })

  it('never hardcodes any real deployment address as a fallback', () => {
    const result = resolveApiBaseUrl(undefined, undefined)
    expect(result).not.toContain('localhost')
    expect(result).not.toMatch(/\d+\.\d+\.\d+\.\d+/)
  })
})
