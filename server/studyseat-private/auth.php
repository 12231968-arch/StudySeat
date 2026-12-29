<?php
// Rate limits use short windows. Do not trust IP addresses supplied by clients.
function limitRequests(string $name, int $maximum, int $seconds): void {
    $key = hash('sha256', $name.'|'.intdiv(time(), $seconds));
    query('INSERT INTO request_counts (bucket,hits,expires_at)
           VALUES (?,1,DATE_ADD(UTC_TIMESTAMP(), INTERVAL ? SECOND))
           ON DUPLICATE KEY UPDATE hits = hits + 1', [$key, $seconds]);
    $count = first('SELECT hits FROM request_counts WHERE bucket=?', [$key]);
    check($count['hits'] <= $maximum, 'Too many tries. Please wait a few minutes.', 429);
}

function newCaptcha(): array {
    $alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
    $answer = '';
    $small = imagecreatetruecolor(97, 30);
    $paper = imagecolorallocate($small, 228, 242, 238);
    $ink = imagecolorallocate($small, 12, 60, 62);
    $line = imagecolorallocate($small, 123, 176, 160);
    imagefill($small, 0, 0, $paper);
    for ($i=0; $i<5; $i++) {
        imageline($small, 0, random_int(0,29), 96, random_int(0,29), $line);
    }
    for ($i=0; $i<5; $i++) {
        $letter = $alphabet[random_int(0,strlen($alphabet)-1)];
        $answer .= $letter;
        imagestring($small, 5, 8+17*$i, random_int(2,12), $letter, $ink);
    }
    ob_start();
    imagepng(imagescale($small, 291, 90));
    $image = ob_get_clean();
    $id = bin2hex(random_bytes(16));
    query('INSERT INTO captchas VALUES (?,?,UTC_TIMESTAMP()+INTERVAL 5 MINUTE)',
          [$id, password_hash($answer, PASSWORD_DEFAULT)]);
    return ['id'=>$id, 'image'=>base64_encode($image)];
}

function useCaptcha(array $data): void {
    $id = field($data, 'captchaId');
    $answer = strtoupper(field($data, 'answer'));
    $row = first('SELECT answer_hash FROM captchas WHERE id=? AND expires_at>UTC_TIMESTAMP()', [$id]);
    $removed = query('DELETE FROM captchas WHERE id=?', [$id])->rowCount();
    check($row && $removed === 1 && password_verify($answer, $row['answer_hash']),
          'The picture code was incorrect or expired. Try the new one.');
}

function getEmail(array $data): string {
    $email = strtolower(field($data, 'email'));
    check(strlen($email) <= 190 && filter_var($email, FILTER_VALIDATE_EMAIL), 'Enter a valid email address.');
    return $email;
}

function sendCode(array $data): array {
    useCaptcha($data);
    $email = getEmail($data);
    limitRequests('email:'.$email, 4, 600);
    check(!first('SELECT id FROM users WHERE email=?', [$email]), 'This email is registered. Sign in instead.', 409);
    $code = (string)random_int(100000,999999);
    $id = bin2hex(random_bytes(16));
    query('INSERT INTO email_codes (id,email,code_hash,expires_at)
           VALUES (?,?,?,UTC_TIMESTAMP()+INTERVAL 10 MINUTE)', [$id, $email, password_hash($code, PASSWORD_DEFAULT)]);
    $sent = sendEmail($email, 'Your StudySeat verification code',
                      "Your code is $code. It expires in 10 minutes. Do not share it.");
    if (!$sent) {
        query('DELETE FROM email_codes WHERE id=?', [$id]);
        throw new Problem('The mail service is unavailable. Please try later.', 503);
    }
    return ['verificationId'=>$id];
}

function newSession(int $id): array {
    $token = bin2hex(random_bytes(32));
    query('INSERT INTO sessions VALUES (?,?,UTC_TIMESTAMP()+INTERVAL 24 HOUR)', [hash('sha256',$token), $id]);
    return ['token'=>$token];
}

function registerAccount(array $data): array {
    global $db;
    $email = getEmail($data);
    $name = field($data, 'name');
    check(strlen($name) <= 80 && !preg_match('/[[:cntrl:]]/', $name), 'Please enter a shorter name.');
    $password = $data['password'] ?? '';
    check(is_string($password) && strlen($password) >= 8 && strlen($password) <= 72 &&
          !str_contains($password, chr(0)), 'Use a password of 8 to 72 bytes.');
    $role = field($data, 'role');
    check(in_array($role, ['student','tutor'], true), 'Choose student or tutor.');
    $subjects = [];
    if ($role === 'tutor') {
        check(is_array($data['subjects'] ?? null) && count($data['subjects'])>0, 'Choose a subject.');
        foreach ($data['subjects'] as $subject) {
            $sid = number($subject);
            check((bool)first('SELECT id FROM subjects WHERE id=?', [$sid]), 'Unknown subject.');
            $subjects[$sid] = $sid;
        }
    }
    $id = field($data,'verificationId');
    $code = field($data,'code');
    // Failed attempts count even when the user record is never inserted.
    $updated = query('UPDATE email_codes SET attempts=attempts+1
                      WHERE id=? AND email=? AND attempts<5 AND expires_at>UTC_TIMESTAMP()', [$id,$email]);
    check($updated->rowCount()===1, 'Request a new verification code.');
    $verification = first('SELECT code_hash FROM email_codes WHERE id=?', [$id]);
    check($verification && password_verify($code,$verification['code_hash']), 'Incorrect verification code.');
    $hash = password_hash($password, PASSWORD_DEFAULT);
    $db->beginTransaction();
    $removed = query('DELETE FROM email_codes WHERE id=? AND email=? AND expires_at>UTC_TIMESTAMP()', [$id,$email]);
    check($removed->rowCount()===1, 'Request a new verification code.');
    query('INSERT INTO users (full_name,email,password_hash,role,verified_at)
           VALUES (?,?,?,?,UTC_TIMESTAMP())', [$name,$email,$hash,$role]);
    $uid = (int)$db->lastInsertId();
    foreach ($subjects as $sid) {
        query('INSERT INTO tutor_subjects VALUES (?,?)', [$uid,$sid]);
    }
    $session = newSession($uid);
    $db->commit();
    return $session;
}

function login(array $data): array {
    useCaptcha($data);
    $email = getEmail($data);
    limitRequests('login:'.$email, 10, 300);
    $row = first('SELECT id,password_hash FROM users WHERE email=?', [$email]);
    $password = $data['password'] ?? '';
    check($row && is_string($password) && strlen($password)<=72 && password_verify($password,$row['password_hash']),
          'Incorrect email or password.', 403);
    return newSession($row['id']);
}

function currentUser(): array {
    $token = $_SERVER['HTTP_X_SESSION_TOKEN'] ?? '';
    $user = first('SELECT u.id,u.full_name,u.role,u.email,
                   TIMESTAMPDIFF(SECOND,UTC_TIMESTAMP(),s.expires_at) AS seconds_left FROM sessions s
                   JOIN users u ON u.id=s.user_id
                   WHERE s.token_hash=? AND s.expires_at>UTC_TIMESTAMP()', [hash('sha256',$token)]);
    check((bool)$user, 'Your session ended. Please sign in again.', 401);
    return $user;
}
