// Stands in for a Vite build: writes the page the browser test visits, so the
// test fails unless the workflow ran `npm run build` before Pest.
import { mkdirSync, writeFileSync } from 'node:fs';

mkdirSync('public', { recursive: true });
writeFileSync(
  'public/index.html',
  '<!doctype html>\n<title>Fixture</title>\n<p id="built"></p>\n' +
    '<script>document.getElementById("built").textContent = "Built by npm run build";</script>\n',
);
