<?php
require_once __DIR__.'/common.php';
require_once __DIR__.'/email.php';
$config = require __DIR__.'/config.php';
date_default_timezone_set($config['timezone']);

check(is_int($config['port']) && $config['port']>0 && $config['port']<=65535,
      'Set the Filess port in the private config file.',503);
check(is_readable($config['ca']), 'Check the database CA file path.',503);
$dsn = 'mysql:host='.$config['host'].';port='.$config['port'].
       ';dbname='.$config['database'].';charset=utf8mb4';
$db = new PDO($dsn, $config['username'], $config['password'], [
    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    PDO::ATTR_EMULATE_PREPARES => false,
    PDO::ATTR_STRINGIFY_FETCHES => false,
    PDO::MYSQL_ATTR_SSL_CA => $config['ca'],
    PDO::MYSQL_ATTR_SSL_VERIFY_SERVER_CERT => true
]);
$tls = first("SHOW SESSION STATUS LIKE 'Ssl_cipher'");
check(!empty($tls['Value']), 'A TLS connection to MySQL is required.',503);

function query(string $sql, array $values = []): PDOStatement {
    global $db;
    $statement = $db->prepare($sql);
    $statement->execute($values);
    return $statement;
}
function first(string $sql, array $values = []) {
    return query($sql, $values)->fetch();
}
function rows(string $sql, array $values = []): array {
    return query($sql, $values)->fetchAll();
}
