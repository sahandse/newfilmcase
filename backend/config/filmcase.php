<?php

return [
    'omdb_key' => env('OMDB_API_KEY'),
    'upera_url' => env('UPERA_API_URL', 'https://seeko.film/api/v1'),
    'upera_ref' => env('UPERA_REF'), 'upera_token' => env('UPERA_TOKEN'),
    'blocked_owners' => array_filter(explode(',', env('UPERA_BLOCKED_OWNERS', ''))),
    'feed_url' => env('CINEMA_FEED_URL', 'https://sahandse.github.io/newfilmcase/data/cinema.json'),
    'google_id' => env('GOOGLE_CLIENT_ID'), 'google_secret' => env('GOOGLE_CLIENT_SECRET'),
    'sms_username' => env('MELIPAYAMAK_USERNAME'), 'sms_password' => env('MELIPAYAMAK_PASSWORD'), 'sms_body' => env('MELIPAYAMAK_BODY_ID'),
];
