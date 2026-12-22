// Default runtime config for local development (`npm run dev` / `vite preview`). Empty =
// same-origin; combined with the Vite dev-server proxy in vite.config.ts, /api/... requests
// during `npm run dev` are forwarded to VITE_API_BASE_URL (see .env.example) just like the
// Docker image's nginx does in production.
// In the Docker image, generate-runtime-config.sh overwrites this file at container startup
// from the API_BASE_URL environment variable, so the same built image works for any deployment
// without rebuilding (see Dockerfile / docker-entrypoint.sh).
window.__PHT_CONFIG__ = {
  apiBaseUrl: '',
}
