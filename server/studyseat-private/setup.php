<?php
// Private, command-line setup only. Never expose an installer over HTTP.
if (PHP_SAPI !== 'cli') {
    http_response_code(403);
    exit;
}
try {
    if (!is_file(__DIR__.'/config.php')) {
        throw new RuntimeException('Create config.php from config.example.php on the host first.');
    }
    require __DIR__.'/database.php';
    $mode = $argv[1] ?? 'install';
    if ($mode === 'install') {
        $tables = rows('SHOW TABLES');
        if ($tables === []) {
            $version = first('SELECT VERSION() AS v')['v'];
            if (stripos($version,'MariaDB')!==false || version_compare($version,'8.0.16','<')) {
                throw new RuntimeException('Select MySQL 8.0.16 or newer.');
            }
            // The included SQL contains simple statements ending in semicolons.
            $sql = file_get_contents(__DIR__.'/StudySeat.sql');
            foreach (explode(';',$sql) as $statement) {
                if (trim($statement)!=='') $db->exec($statement);
            }
            echo "Imported StudySeat.sql.\n";
        } else {
            echo "Database already contains tables. Skipped import and left the data unchanged.\n";
        }
        $expected = ['users','subjects','tutor_subjects','rooms','slots','reservations',
                     'reminders','sessions','captchas','email_codes','request_counts','schedule_lock'];
        $names = query('SHOW TABLES')->fetchAll(PDO::FETCH_COLUMN);
        if (array_diff($expected,$names) || !first('SELECT id FROM schedule_lock WHERE id=1') ||
            !first('SELECT id FROM rooms LIMIT 1') || !first('SELECT id FROM subjects LIMIT 1')) {
            throw new RuntimeException('Setup incomplete. Check that you selected the correct empty database.');
        }
        echo "Ready. All 12 StudySeat tables are present.\n";
        if (!extension_loaded('gd')) echo "Enable GD for the CAPTCHA.\n";
        if (empty($config['from']) || (empty($config['app_password']) && empty($config['brevo_key']))) {
            echo "Next, add the email settings before registering.\n";
        }
    } elseif ($mode === 'admin') {
        // Promote a separate verified student account before it makes bookings.
        $email = strtolower(trim($argv[2] ?? ''));
        check((bool)filter_var($email,FILTER_VALIDATE_EMAIL),'Provide the email of your verified admin account.');
        $changed = query("UPDATE users SET role='admin' WHERE email=? AND role='student'
                           AND verified_at IS NOT NULL AND NOT EXISTS
                           (SELECT 1 FROM reservations WHERE student_id=users.id)", [$email]);
        echo $changed->rowCount()===1 ? "Admin enabled. Sign in again.\n" :
                                       "No change. Check the verified email, role and bookings.\n";
    } else {
        throw new RuntimeException('Choose install or admin.');
    }
} catch (PDOException $error) {
    echo 'MySQL setup failed. SQLSTATE '.$error->getCode().', driver code '.($error->errorInfo[1]??'unknown').".\n";
    echo "Check the host, port, user, database name, password and trusted certificate.\n";
    exit(1);
} catch (Throwable $error) {
    echo ($error instanceof RuntimeException || $error instanceof Problem)
          ? $error->getMessage()."\n" : "Check config.php and the PHP extensions.\n";
    exit(1);
}
