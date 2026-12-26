<?php

namespace Scrapkit\Fixture;

use Illuminate\Support\ServiceProvider;

class FixtureServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->instance('fixture', 'booted');
    }
}
