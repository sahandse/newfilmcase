import {defineConfig} from 'vite';
export default defineConfig({base:process.env.PAGES_BASE || '/newfilmcase/',build:{outDir:'dist',emptyOutDir:true},server:{host:'0.0.0.0'}});
