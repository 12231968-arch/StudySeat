<?php
// Railway provides a per-project private network. Never accept a public MySQL address here.
$connection = parse_url((string)getenv('DATABASE_URL'));
if (!is_array($connection) || ($connection['scheme'] ?? '') !== 'mysql'
    || !preg_match('/^[a-z0-9-]+[.]railway[.]internal$/iD', $connection['host'] ?? '')
    || !preg_match('~^/[A-Za-z0-9_-]+$~D', $connection['path'] ?? '')
    || empty($connection['user']) || empty($connection['pass'])
    || !getenv('RAILWAY_PROJECT_ID')) {
    throw new RuntimeException('Set DATABASE_URL to the internal MySQL reference on Railway.');
}
return [
    'host' => $connection['host'],
    'port' => $connection['port'] ?? 3306,
    'database' => substr($connection['path'], 1),
    'username' => rawurldecode($connection['user']),
    'password' => rawurldecode($connection['pass']),
    'timezone' => 'Asia/Beirut',
    'railway_private' => true,
    'from' => (string)getenv('MAIL_FROM'),
    'brevo_key' => (string)getenv('BREVO_API_KEY')
];
