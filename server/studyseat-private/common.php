<?php
// Input and scheduling helpers also used by the standalone tests.
class Problem extends Exception {}

function check(bool $ok, string $message, int $status = 422): void {
    if (!$ok) {
        throw new Problem($message, $status);
    }
}

function field(array $data, string $key): string {
    $value = $data[$key] ?? '';
    check(is_string($value) && trim($value) !== '', "Please fill in $key.");
    return trim($value);
}

function number($value): int {
    check(is_int($value) && $value > 0, 'Choose a valid item.');
    return $value;
}

function moment(string $date, string $time): string {
    $input = "$date $time";
    $d = DateTimeImmutable::createFromFormat('!Y-m-d H:i', $input);
    check($d && $d->format('Y-m-d H:i') === $input, 'Check the date and time.');
    return $d->format('Y-m-d H:i:s');
}

function timeRange(array $data): array {
    $date = field($data, 'date');
    $start = moment($date, field($data, 'start'));
    $end = moment($date, field($data, 'end'));
    check($start < $end, 'Choose an end time after the start time.');
    return [$start, $end];
}

// Strict comparisons let two sessions meet at the same minute.
function overlaps(string $start, string $end, string $otherStart, string $otherEnd): bool {
    return $start < $otherEnd && $otherStart < $end;
}

function checkSeats(int $taken, int $capacity): void {
    check($taken < $capacity, 'That room is now full. Search again.', 409);
}

function checkEditable(array $slot, int $owner, string $now): void {
    check($slot['tutor_id'] == $owner, 'This slot belongs to another tutor.', 403);
    check($slot['starts_at'] > $now, 'This session has already started.', 409);
    check($slot['booked'] == 0, 'A booked session cannot be changed or removed.', 409);
}

function due(DateTimeImmutable $now, DateTimeImmutable $start): bool {
    $seconds = $start->getTimestamp() - $now->getTimestamp();
    return $seconds > 0 && $seconds <= 3600;
}
