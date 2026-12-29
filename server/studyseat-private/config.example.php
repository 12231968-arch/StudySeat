<?php
// Make a copy called config.php on the online host, outside www.
// Paste individual Filess connection fields, not a mysql:// connection string.
return [
    'host' => 'HOST_FROM_FILESS',
    'port' => 0, // Replace 0 with the port number from Filess, without quotes.
    'database' => 'FULL_DATABASE_NAME',
    'username' => 'MYSQL_USERNAME',
    'password' => 'MYSQL_PASSWORD',
    'timezone' => 'Asia/Beirut',
    'from' => '', // Project Gmail address for the verification and reminder emails.
    'app_password' => '', // Google App Password for that mailbox. Never the normal password.
    // For an endpoint with a provider-specific CA, put the provider CA file
    // in this private directory and change this value to __DIR__.'/ca.pem'.
    'ca' => '/etc/ssl/certs/ca-certificates.crt',
];
