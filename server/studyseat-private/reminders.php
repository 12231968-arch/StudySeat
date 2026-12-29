<?php
// Online host only. Run once per minute with the host's PHP command.
if (PHP_SAPI !== 'cli') {
    http_response_code(403);
    exit;
}
require __DIR__.'/database.php';
require __DIR__.'/schedule.php';

// Keeps a slow mail run from overlapping the next scheduled run.
$lockName = "studyseat_".substr(hash("sha256", $config["database"]),0,24);
if (first('SELECT GET_LOCK(?,0) AS acquired', [$lockName])['acquired'] != 1) {
    exit;
}
$now = new DateTimeImmutable();
$slots = rows(SLOT_INFO.' WHERE starts_at>? AND starts_at<=?
               AND EXISTS (SELECT 1 FROM reservations v WHERE v.slot_id=s.id)',
              [$now->format('Y-m-d H:i:s'), $now->modify('+2 hours')->format('Y-m-d H:i:s')]);
foreach ($slots as $slot) {
    $start = new DateTimeImmutable($slot['starts_at']);
    if (!due($now, $start)) {
        continue;
    }
    $people = rows('SELECT id,email FROM users WHERE (id=? OR id IN
        (SELECT student_id FROM reservations WHERE slot_id=?))
        AND id NOT IN (SELECT user_id FROM reminders WHERE slot_id=?)',
        [$slot['tutor_id'],$slot['id'],$slot['id']]);
    $body = $slot['subject'].' starts at '.$start->format('H:i').' on '.$start->format('D j M').
            ' ('.$config['timezone'].').'.PHP_EOL.'Room: '.$slot['room'].PHP_EOL.'Tutor: '.$slot['tutor'];
    foreach ($people as $person) {
        if (sendEmail($person['email'], 'StudySeat | Upcoming session', $body)) {
            query('INSERT INTO reminders VALUES (?,?,UTC_TIMESTAMP())', [$slot['id'],$person['id']]);
        } else {
            error_log('StudySeat mail failed for slot '.$slot['id']);
        }
    }
}
foreach (['captchas','email_codes','sessions','request_counts'] as $table) {
    query("DELETE FROM $table WHERE expires_at<=UTC_TIMESTAMP()");
}
query('SELECT RELEASE_LOCK(?)', [$lockName]);
