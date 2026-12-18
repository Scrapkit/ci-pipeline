<?php

// The self-test runs pest.yml on this Pest 5 project with no database (the
// database path is covered on the Pest 4 fixture): the DB_* variables must point
// at the service the workflow started, or be absent when there is none.
test('the test database answers', function () {
    $connection = getenv('DB_CONNECTION');

    if ($connection === false) {
        foreach (['DB_HOST', 'DB_PORT', 'DB_DATABASE', 'DB_USERNAME', 'DB_PASSWORD'] as $name) {
            expect(getenv($name))->toBeFalse();
        }

        return;
    }

    $driver = match ($connection) {
        'mariadb', 'mysql' => 'mysql',
        'pgsql' => 'pgsql',
    };

    $pdo = new PDO(
        sprintf('%s:host=%s;port=%s;dbname=%s', $driver, getenv('DB_HOST'), getenv('DB_PORT'), getenv('DB_DATABASE')),
        getenv('DB_USERNAME'),
        getenv('DB_PASSWORD') ?: null,
    );

    expect(getenv('DB_DATABASE'))->toBe('testing')
        ->and((int) $pdo->query('SELECT 1')->fetchColumn())->toBe(1);
});
