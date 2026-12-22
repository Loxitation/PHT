import vue from '@vitejs/plugin-vue'
import { defineConfig, loadEnv } from 'vite'

// https://vite.dev/config/
export default defineConfig(({ mode }) => {
  // Mirrors the Docker image's same-origin /api/ proxy (see nginx.conf.template) during
  // `npm run dev`, so local development needs no CORS configuration either. The target is a
  // generic localhost dev-server default (matching the server's own local-dev instructions),
  // never a real deployment address, and is overridable via VITE_API_BASE_URL in .env.local.
  const env = loadEnv(mode, process.cwd(), '')

  return {
    plugins: [vue()],
    server: {
      proxy: {
        '/api': {
          target: env.VITE_API_BASE_URL || 'http://localhost:8000',
          changeOrigin: true,
        },
      },
    },
  }
})
