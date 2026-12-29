<?php
// Place this one file at www/studyseat/index.php.
ini_set('display_errors','0');
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
$private = dirname(__DIR__, 2).'/studyseat-private';

function handle(): array {
    $action = $_GET['action'] ?? 'health';
    $read = in_array($action, ['health','captcha','dashboard'], true);
    $method = $read ? 'GET' : 'POST';
    check($_SERVER['REQUEST_METHOD']===$method, 'Incorrect request method.', 405);
    $data = [];
    if (!$read) {
        $body = file_get_contents('php://input', false, null, 0, 16385);
        check(strlen($body) <= 16384, 'Request is too large.', 413);
        $data = json_decode($body, true);
        check(is_array($data), 'Expected JSON.', 400);
    }
    if ($action==='health') {
        first('SELECT id FROM subjects LIMIT 1');
        return ['app'=>'StudySeat','status'=>'online'];
    }
    if (in_array($action,['captcha','login','sendCode','register'],true)) {
        limitRequests('ip:'.($_SERVER['REMOTE_ADDR'] ?? 'unknown'), 120, 300);
    }
    switch ($action) {
        case 'captcha':
            return newCaptcha()+['subjects'=>rows('SELECT * FROM subjects ORDER BY name')];
        case 'sendCode': return sendCode($data);
        case 'register': return registerAccount($data);
        case 'login': return login($data);
    }
    $user = currentUser();
    switch ($action) {
        case 'dashboard': return dashboard($user);
        case 'logout':
            query('DELETE FROM sessions WHERE token_hash=?', [hash('sha256',$_SERVER['HTTP_X_SESSION_TOKEN'])]);
            return ['ok'=>true];
        case 'search':
            check($user['role']==='student', 'Students only.', 403);
            return searchSlots($user['id'],$data);
        case 'add':
        case 'edit':
        case 'delete':
        case 'reserve':
            return changeSchedule($user,$action,$data);
        default: throw new Problem('Unknown action.',404);
    }
}

try {
    require $private.'/database.php';
    require $private.'/auth.php';
    require $private.'/schedule.php';
    $result = handle();
    echo json_encode($result, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE);
} catch (Throwable $error) {
    if (isset($db) && $db->inTransaction()) {
        $db->rollBack();
    }
    if ($error instanceof Problem) {
        http_response_code($error->getCode());
        $message = $error->getMessage();
    } elseif ($error instanceof PDOException && ($error->errorInfo[1] ?? 0)===1062) {
        http_response_code(409);
        $message = 'This record already exists. Refresh and try again.';
    } else {
        error_log('StudySeat: '.get_class($error).' at '.basename($error->getFile()).' line '.$error->getLine());
        http_response_code(500);
        $message = 'The server could not complete the request. Check the host configuration.';
    }
    echo json_encode(['error'=>$message]);
}
