<?php
// All panels read the same room counts. A student sees only their own bookings.
const SLOT_INFO = 'SELECT s.id,s.subject_id,s.room_id,s.tutor_id,s.starts_at,s.ends_at,
    u.full_name AS tutor,b.name AS subject,r.name AS room,r.capacity,
    (SELECT COUNT(*) FROM reservations v WHERE v.slot_id=s.id) AS booked
    FROM slots s JOIN users u ON s.tutor_id=u.id JOIN subjects b ON b.id=s.subject_id
    JOIN rooms r ON r.id=s.room_id ';

function searchSlots(int $student, array $data): array {
    [$start,$end] = timeRange($data);
    $subject = number($data['subject']);
    $sql = SLOT_INFO.' WHERE s.subject_id=? AND s.starts_at>=? AND s.ends_at<=?
        AND s.starts_at>?
        AND NOT EXISTS (
            SELECT 1 FROM reservations v JOIN slots mine ON mine.id=v.slot_id
            WHERE v.student_id=? AND mine.starts_at<s.ends_at AND mine.ends_at>s.starts_at
        )
        HAVING booked < capacity ORDER BY s.starts_at, tutor';
    $items = rows($sql, [$subject,$start,$end,date('Y-m-d H:i:s'),$student]);
    return ['slots'=>$items];
}

function dashboard(array $user): array {
    $uid = $user['id'];
    $now = date('Y-m-d H:i:s');
    $page = ['user'=>$user, 'now'=>$now, 'timezone'=>date_default_timezone_get()];
    if ($user['role'] === 'student') {
        $page['subjects'] = rows('SELECT * FROM subjects ORDER BY name');
        $page['slots'] = rows(SLOT_INFO.' JOIN reservations mine ON mine.slot_id=s.id
                               WHERE mine.student_id=? ORDER BY s.starts_at', [$uid]);
    } elseif ($user['role'] === 'tutor') {
        $page['subjects'] = rows('SELECT b.* FROM subjects b JOIN tutor_subjects t ON b.id=t.subject_id
                                  WHERE t.tutor_id=? ORDER BY b.name', [$uid]);
        $page['rooms'] = rows('SELECT * FROM rooms ORDER BY name');
        $page['slots'] = rows(SLOT_INFO.' WHERE s.tutor_id=? ORDER BY s.starts_at', [$uid]);
        $page['students'] = rows('SELECT v.slot_id,u.full_name FROM reservations v
                                  JOIN slots s ON s.id=v.slot_id JOIN users u ON v.student_id=u.id
                                  WHERE s.tutor_id=? ORDER BY u.full_name', [$uid]);
    } else {
        $page['tutors'] = rows("SELECT u.id,u.full_name,
            (SELECT GROUP_CONCAT(b.name ORDER BY b.name SEPARATOR ', ') FROM tutor_subjects t
             JOIN subjects b ON b.id=t.subject_id WHERE t.tutor_id=u.id) AS subjects
            FROM users u WHERE u.role='tutor' ORDER BY u.full_name");
        $page['slots'] = rows(SLOT_INFO.' ORDER BY s.starts_at');
        $page['history'] = rows('SELECT v.slot_id,u.full_name,v.reserved_at
                                 FROM reservations v JOIN users u ON u.id=v.student_id
                                 JOIN slots s ON s.id=v.slot_id ORDER BY s.starts_at DESC,u.full_name');
        // Count completed reservations and distinct completed booked sessions separately.
        $page['helpers'] = rows("SELECT u.id,u.full_name,COUNT(v.id) AS helped,
              COUNT(DISTINCT v.slot_id) AS sessions
              FROM users u LEFT JOIN slots s ON u.id=s.tutor_id AND s.ends_at<=?
              LEFT JOIN reservations v ON v.slot_id=s.id WHERE u.role='tutor'
              GROUP BY u.id,u.full_name ORDER BY helped DESC,sessions DESC,u.full_name", [$now]);
    }
    return $page;
}

// The row lock is acquired before reading the schedule. The next writer must
// wait until all checks and the write have finished, including for the last seat.
function changeSchedule(array $user, string $action, array $data): array {
    global $db;
    $db->beginTransaction();
    check((bool)first('SELECT id FROM schedule_lock WHERE id=1 FOR UPDATE'), 'Scheduling unavailable.', 503);
    $now = date('Y-m-d H:i:s');
    $uid = (int)$user['id'];
    if ($action === 'reserve') {
        check($user['role']==='student', 'Students only.', 403);
        $id = number($data['id'] ?? null);
        $slot = first(SLOT_INFO.' WHERE s.id=?', [$id]);
        check((bool)$slot, 'This session is no longer available.', 404);
        // Do not let a student unknowingly book a slot edited after search.
        foreach (['starts_at','ends_at','room_id','subject_id'] as $key) {
            check(($data[$key] ?? null) == $slot[$key], 'The session changed. Search again.', 409);
        }
        check($slot['starts_at'] > $now, 'This session has started.', 409);
        checkSeats($slot['booked'], $slot['capacity']);
        $mine = rows('SELECT starts_at,ends_at FROM slots s JOIN reservations v ON s.id=v.slot_id
                      WHERE v.student_id=? AND s.ends_at>?', [$uid,$now]);
        foreach ($mine as $other) {
            check(!overlaps($slot['starts_at'],$slot['ends_at'],$other['starts_at'],$other['ends_at']),
                  'This overlaps one of your reservations.', 409);
        }
        query('INSERT INTO reservations (slot_id,student_id,reserved_at) VALUES (?,?,UTC_TIMESTAMP())', [$id,$uid]);
    } else {
        check($user['role']==='tutor', 'Tutors only.', 403);
        $id = 0;
        if ($action !== 'add') {
            $id = number($data['id'] ?? null);
            $slot = first(SLOT_INFO.' WHERE s.id=?', [$id]);
            check((bool)$slot, 'Slot no longer exists.', 404);
            checkEditable($slot, $uid, $now);
        }
        if ($action === 'delete') {
            query('DELETE FROM slots WHERE id=?', [$id]);
        } else {
            [$start,$end] = timeRange($data);
            check($start > $now, 'Choose a start time in the future.');
            $room = number($data['room'] ?? null);
            $subject = number($data['subject'] ?? null);
            check((bool)first('SELECT id FROM rooms WHERE id=?', [$room]), 'Unknown room.');
            check((bool)first('SELECT tutor_id FROM tutor_subjects WHERE tutor_id=? AND subject_id=?',
                             [$uid,$subject]), 'Choose a subject you teach.');
            $others = rows('SELECT tutor_id,starts_at,ends_at FROM slots WHERE id<>? AND
                            (tutor_id=? OR room_id=?) AND ends_at>?', [$id,$uid,$room,$now]);
            foreach ($others as $other) {
                if (overlaps($start,$end,$other['starts_at'],$other['ends_at'])) {
                    throw new Problem($other['tutor_id']==$uid
                        ? 'You already have a slot at this time.' : 'This room is already booked.', 409);
                }
            }
            if ($action === 'add') {
                query('INSERT INTO slots (subject_id,room_id,starts_at,ends_at,tutor_id)
                       VALUES (?,?,?,?,?)', [$subject,$room,$start,$end,$uid]);
            } else {
                query('UPDATE slots SET subject_id=?,room_id=?,starts_at=?,ends_at=? WHERE id=?',
                      [$subject,$room,$start,$end,$id]);
            }
        }
    }
    $db->commit();
    return ['ok'=>true];
}
