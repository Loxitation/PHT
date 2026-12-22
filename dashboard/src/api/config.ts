/** Base URL for the PHT server API.
 *
 * Resolution order:
 * 1. Runtime config from public/config.js (window.__PHT_CONFIG__) - this is what the Docker
 *    image uses, rewritten at container startup from the API_BASE_URL env var (empty by
 *    default = same-origin, proxied by this image's own nginx; see nginx.conf.template and
 *    generate-runtime-config.sh), so one built image works for any deployment without a
 *    rebuild.
 * 2. Vite build-time env var (VITE_API_BASE_URL), used for local `npm run dev` / `npm run
 *    build` outside Docker.
 * 3. Empty string (same-origin): relative /api/... requests resolve against whatever origin
 *    served the page. No real deployment address is ever hardcoded here.
 *
 * Exported as a pure function (in addition to the resolved constant below) so the resolution
 * order itself is directly unit-testable without needing to mock/reset Vite's import.meta.env
 * module state - see config.test.ts.
 */
export function resolveApiBaseUrl(
  runtimeConfig: { apiBaseUrl?: string } | undefined,
  viteEnvValue: string | undefined,
): string {
  return runtimeConfig?.apiBaseUrl ?? viteEnvValue ?? ''
}

export const API_BASE_URL: string = resolveApiBaseUrl(
  window.__PHT_CONFIG__,
  import.meta.env.VITE_API_BASE_URL,
)
