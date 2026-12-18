<?php

// The self-test runs pest-browser.yml on this project: no Laravel, so the test
// serves the page `npm run build` wrote itself, and Chromium, installed by the
// workflow, must open it and run its script.
beforeAll(function () {
    $GLOBALS['fixtureServer'] = proc_open(
        [PHP_BINARY, '-S', '127.0.0.1:8765', '-t', dirname(__DIR__, 2).'/public'],
        [['pipe', 'r'], ['file', '/dev/null', 'w'], ['file', '/dev/null', 'w']],
        $pipes,
    );

    for ($i = 0; $i < 50 && ! @fsockopen('127.0.0.1', 8765); $i++) {
        usleep(100_000);
    }
});

afterAll(function () {
    proc_terminate($GLOBALS['fixtureServer']);
});

test('the built page runs in the browser', function () {
    visit('http://127.0.0.1:8765/')->assertSee('Built by npm run build');
});
