import { defineConfig } from 'vite';

// Relative base so the build also works from a GitHub Pages project path
// (https://<user>.github.io/<repo>/) without extra configuration.
export default defineConfig({
  base: './',
});
