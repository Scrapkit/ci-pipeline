<?php

use Orchestra\Testbench\TestCase;
use Scrapkit\Fixture\FixtureServiceProvider;

uses(TestCase::class);

it('boots the package on the Laravel version Testbench brings', function () {
    $this->app->register(FixtureServiceProvider::class);

    expect($this->app->make('fixture'))->toBe('booted');
});
