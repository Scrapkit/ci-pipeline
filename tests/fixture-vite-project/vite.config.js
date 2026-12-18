import { execFileSync } from 'node:child_process';
import { defineConfig } from 'vite';

// Runs artisan when the build starts, as Wayfinder's plugin does: it needs
// PHP, the Composer dependencies and the Laravel environment, which Vite Build
// sets up first because the project has an artisan file.
export default defineConfig({
    plugins: [
        {
            name: 'fixture-artisan',
            buildStart() {
                execFileSync('php', ['artisan', 'fixture:generate'], { stdio: 'inherit' });
            },
        },
    ],
});
