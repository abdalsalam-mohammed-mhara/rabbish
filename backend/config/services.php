<?php

return [
    'google' => [
        // OAuth client ids allowed as token audience. The apps pass the WEB client id as serverClientId,
        // so normally this is one value. Comma-separated.
        'client_ids' => array_values(array_filter(array_map('trim', explode(',', (string) env('GOOGLE_CLIENT_IDS', ''))))),
    ],

    'sms' => [
        'url' => env('SMS_URL'),
        'token' => env('SMS_TOKEN'),
        'sender' => env('SMS_SENDER', 'Rabbish'),
        'to_field' => env('SMS_TO_FIELD', 'to'),
        'message_field' => env('SMS_MESSAGE_FIELD', 'message'),
        'sender_field' => env('SMS_SENDER_FIELD', 'from'),
        'strip_plus' => (bool) env('SMS_STRIP_PLUS', false),
    ],

    // auto = FCM when the service-account file exists, otherwise the log.
    'push' => ['driver' => env('PUSH_DRIVER', 'auto')],
];
