import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// https://vite.dev/config/
export default defineConfig(({ command }) => ({
  plugins: [react()],
  server: {
    proxy: {
      '/xs2event-proxy': {
        target: 'https://api.rondosportstravel.com',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/xs2event-proxy/, ''),
        secure: true,
      },
      '/api': {
        target: 'http://rondoapi.local',
        changeOrigin: true,
        secure: false,
      },
    },
  },
  build: {
    outDir: 'dist',
    sourcemap: false,
    minify: 'esbuild',
    target: 'es2015',
    chunkSizeWarningLimit: 1000,
    rollupOptions: {
      output: {
        manualChunks: {
          vendor: ['react', 'react-dom', 'react-router-dom'],
          stripe: ['@stripe/react-stripe-js', '@stripe/stripe-js'],
        },
      },
    },
  },
  // Only strip console/debugger in production builds, not in dev
  esbuild: command === 'build' ? { drop: ['console', 'debugger'] } : {},
}))
