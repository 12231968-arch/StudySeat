<?php
// The free hosting plan allows HTTPS mail APIs. Only the PHP service holds the key.
function sendEmail(string $email, string $title, string $body): bool {
    global $config;
    $key = trim($config['brevo_key']);
    check(filter_var($config['from'], FILTER_VALIDATE_EMAIL) && $key !== '' && !preg_match('/[\r\n]/', $key),
          'Email is not configured on this server.', 503);
    check(filter_var($email, FILTER_VALIDATE_EMAIL) && !preg_match('/[\r\n]/', $title),
          'Invalid message address or subject.');
    $data = [
        'sender' => ['email' => $config['from'], 'name' => 'StudySeat'],
        'to' => [['email' => $email]],
        'subject' => $title,
        'textContent' => $body
    ];
    $request = curl_init('https://api.brevo.com/v3/smtp/email');
    curl_setopt_array($request, [
        CURLOPT_POST => true,
        CURLOPT_POSTFIELDS => json_encode($data, JSON_THROW_ON_ERROR),
        CURLOPT_HTTPHEADER => ['Content-Type: application/json', 'api-key: '.$key],
        CURLOPT_CONNECTTIMEOUT => 5, CURLOPT_TIMEOUT => 12,
        CURLOPT_RETURNTRANSFER => true
    ]);
    $result = curl_exec($request);
    $status = curl_getinfo($request, CURLINFO_RESPONSE_CODE);
    curl_close($request);
    if ($result !== false && $status === 201) return true;
    error_log('StudySeat mail request failed with HTTP status '.$status);
    return false;
}
