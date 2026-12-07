import {defineConfig} from 'electron-vite';

export default defineConfig({
  main: {
    build: {
      rollupOptions: {
        input: 'src/main.ts',
        output: {entryFileNames: 'main.cjs'},
      },
    },
  },
  preload: {
    build: {
      rollupOptions: {
        input: 'src/preload.ts',
        output: {entryFileNames: 'preload.cjs'},
      },
    },
  },
  renderer: {
    root: '.',
    base: './',
    build: {rollupOptions: {input: 'index.html'}},
  },
});
