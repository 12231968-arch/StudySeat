<?php
// Pure PHP checks. No database, web server, email delivery or account is used.
require __DIR__.'/../server/studyseat-private/common.php';
require __DIR__.'/../server/studyseat-private/auth.php';
date_default_timezone_set('Asia/Beirut');

$passed = 0;
function test(bool $condition, string $label): void {
    global $passed;
    if (!$condition) throw new Exception("FAILED: $label");
    $passed++;
    echo "OK  $label".PHP_EOL;
}
function rejects(callable $action,int $status,string $label): void {
    try {
        $action();
    } catch (Problem $e) {
        test($e->getCode()===$status,$label);
        return;
    }
    throw new Exception("Expected rejection: $label");
}

[$a,$b]=timeRange(['date'=>'2027-01-12','start'=>'10:00','end'=>'11:00']);
test($a==='2027-01-12 10:00:00' && $b==='2027-01-12 11:00:00','same-day time range');
test(!overlaps($a,$b,$b,'2027-01-12 11:30:00'),'back-to-back slots');
test(!overlaps('2027-01-12 09:00:00',$a,$a,$b),'adjacent previous slot');
test(overlaps($a,$b,$a,$b),'identical slots');
test(overlaps($a,$b,'2027-01-12 10:59:00','2027-01-12 12:00:00'),'one-minute overlap');
test(overlaps($a,$b,'2027-01-12 09:00:00','2027-01-12 12:00:00'),'overlap by containment');
test(!overlaps($a,$b,'2027-01-13 10:00:00','2027-01-13 11:00:00'),'different days');
rejects(fn()=>timeRange(['date'=>'2027-01-12','start'=>'11:00','end'=>'11:00']),422,'empty interval');
rejects(fn()=>timeRange(['date'=>'2027-01-12','start'=>'11:00','end'=>'10:00']),422,'reversed interval');
rejects(fn()=>moment('2027-02-29','09:00'),422,'invalid date');
rejects(fn()=>moment('2027-01-12','25:00'),422,'invalid hour');
checkSeats(2,3);
test(true,'last remaining seat is available');
rejects(fn()=>checkSeats(3,3),409,'full room');
rejects(fn()=>checkSeats(4,3),409,'overfull room');
$free=['tutor_id'=>3,'booked'=>0,'starts_at'=>$b];
checkEditable($free,3,$a);
test(true,'owner can edit free future slot');
rejects(fn()=>checkEditable($free,4,$a),403,'other tutor cannot edit');
rejects(fn()=>checkEditable($free,3,$b),409,'already started');
rejects(fn()=>checkEditable(['booked'=>1]+$free,3,$a),409,'booked slot is locked');
$start=new DateTimeImmutable($b);
test(!due($start->modify('-61 minutes'),$start),'no early mail');
test(due($start->modify('-60 minutes'),$start),'reminder at one hour');
test(due($start->modify('-10 minutes'),$start),'late booking or retry');
test(!due($start,$start),'no mail after start');
test(getEmail(['email'=>'  A@Example.org '])==='a@example.org','email normalization');
rejects(fn()=>getEmail(['email'=>'a..b@']),422,'bad address');
rejects(fn()=>registerAccount(['role'=>'admin','name'=>'Example','email'=>'test@example.org','password'=>'test-password']),422,'admin self-registration is blocked');
rejects(fn()=>registerAccount(['role'=>'tutor','name'=>'Example','email'=>'test@example.org','password'=>'test-password','subjects'=>[]]),422,'tutors must select subjects');

// Only replace the CAPTCHA insertion during this isolated image check.
function query(string $sql,array $args):void {
    if (!str_contains($sql,'INSERT INTO captchas') || count($args)!==2) throw new Exception('Unexpected query');
}
$image=newCaptcha();
$size=getimagesizefromstring(base64_decode($image['image']));
test($size[0]===291 && $size[1]===90 && $size['mime']==='image/png','valid CAPTCHA image');
test(strlen($image['id'])===32 && !isset($image['answer']),'challenge answer kept off client');
echo "$passed checks passed".PHP_EOL;
