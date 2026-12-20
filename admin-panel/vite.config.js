import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// الموقع بيتنشر على GitHub Pages تحت /tamreedy/admin/
export default defineConfig({
  plugins: [react()],
  base: '/tamreedy/admin/',
  build: { outDir: 'dist' },
});
