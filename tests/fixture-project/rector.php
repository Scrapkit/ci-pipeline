<?php

use Rector\Config\RectorConfig;

// A relative cache directory, which Rector reads from where it runs: the
// self-test passes the same one as cache-directory, so Rector Check has to
// resolve it before caching it.
return RectorConfig::configure()
    ->withPaths([__DIR__.'/src'])
    ->withCache(cacheDirectory: 'var/rector')
    ->withPreparedSets(deadCode: true);
