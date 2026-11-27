<?php

return [

    'paths' => ['api/*'],

    'allowed_methods' => ['*'],

    /*
     * Comma-separated list, e.g. "https://people.zylu.com,http://localhost:8080".
     * The default "*" keeps local development friction-free.
     */
    'allowed_origins' => array_values(array_filter(array_map(
        'trim',
        explode(',', (string) env('CORS_ALLOWED_ORIGINS', '*'))
    ))),

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 3600,

    'supports_credentials' => false,

];
