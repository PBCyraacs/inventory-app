import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  server: {
    // Stop with an error if port 5173 is taken, instead of starting a second copy on 5174.
    strictPort: true,
    // Pass these requests on to the Python backend, so the page can just fetch('/items').
    proxy: {
      '/items': 'http://127.0.0.1:8000',
      '/barcode': 'http://127.0.0.1:8000',
      '/weather': 'http://127.0.0.1:8000',
      '/holidays': 'http://127.0.0.1:8000',
      '/alerts': 'http://127.0.0.1:8000',
    },
  },
})
