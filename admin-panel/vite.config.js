import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// الموقع بيتنشر على GitHub Pages على جذر المشروع: /tamreedy/
export default defineConfig({
  plugins: [react()],
  base: '/tamreedy/',
  build: { outDir: 'dist' },
});
