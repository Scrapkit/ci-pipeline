<?php

// The self-test runs pest.yml on this project with database "mariadb": the
// DB_* variables must point at the service the workflow started.
test('the test database answers', function () {
    $connection = getenv('DB_CONNECTION');
    expect($connection)->toBe('mariadb');

    $pdo = new PDO(
        sprintf('mysql:host=%s;port=%s;dbname=%s', getenv('DB_HOST'), getenv('DB_PORT'), getenv('DB_DATABASE')),
        getenv('DB_USERNAME'),
        getenv('DB_PASSWORD') ?: null,
    );

    expect((int) $pdo->query('SELECT 1')->fetchColumn())->toBe(1);
});
