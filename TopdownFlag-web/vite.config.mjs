import { defineConfig } from 'vite';

export default defineConfig({
  esbuild: { jsx: 'automatic' },
  server: {
    proxy: {
      // Express checks the browser origin against the original host for writes.
      '/api': { target: 'http://localhost:3001', changeOrigin: false },
      '/game': 'http://localhost:3001',
    },
  },
  publicDir: false,
});
