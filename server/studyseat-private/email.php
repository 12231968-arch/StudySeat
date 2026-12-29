<?php
// The website and the scheduled job use the same mailbox.
// cURL handles the encrypted SMTP connection and sender authentication.
function sendEmail(string $email, string $title, string $body): bool {
    global $config;
    $sender = $config['from'];
    $pass = str_replace(' ', '', trim($config['app_password']));
    check(filter_var($sender, FILTER_VALIDATE_EMAIL) && strlen($pass)===16,
          'Configure the project Gmail and App Password on the server.',503);
    check(filter_var($email, FILTER_VALIDATE_EMAIL) && !preg_match('/[\r\n]/', $title),
          'Invalid message address or subject.');
    check(function_exists('curl_version') && in_array('smtps',curl_version()['protocols'],true),
          'The host must support secure SMTP through PHP cURL.',503);
    $message = "From: StudySeat <$sender>\r\nTo: <$email>\r\n".
               'Date: '.date(DATE_RFC2822)."\r\nSubject: $title\r\n".
               "MIME-Version: 1.0\r\nContent-Type: text/plain; charset=UTF-8\r\n".
               "Content-Transfer-Encoding: base64\r\n\r\n".chunk_split(base64_encode($body));
    $file = fopen('php://memory','r+');
    fwrite($file,$message);
    rewind($file);
    $request = curl_init('smtps://smtp.gmail.com:465');
    curl_setopt_array($request,[
        CURLOPT_USERNAME=>$sender, CURLOPT_PASSWORD=>$pass,
        CURLOPT_MAIL_FROM=>"<$sender>", CURLOPT_MAIL_RCPT=>["<$email>"],
        CURLOPT_UPLOAD=>true, CURLOPT_INFILE=>$file, CURLOPT_INFILESIZE=>strlen($message),
        CURLOPT_RETURNTRANSFER=>true, CURLOPT_CONNECTTIMEOUT=>5, CURLOPT_TIMEOUT=>12,
        CURLOPT_SSL_VERIFYPEER=>true, CURLOPT_SSL_VERIFYHOST=>2
    ]);
    $ok = curl_exec($request)!==false;
    if (!$ok) error_log('StudySeat mail failed, cURL code '.curl_errno($request));
    fclose($file);
    return $ok;
}
