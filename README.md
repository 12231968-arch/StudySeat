# StudySeat for Android

The Flutter app calls a PHP API backed by online MySQL. Only the web service needs a public HTTPS address. The SQL submission is [StudySeat.sql](server/studyseat-private/StudySeat.sql).

## Railway deployment

1. In a Railway project, add a private MySQL 8.0.16 or newer service named `MySQL`. Keep its data volume attached. Use a new empty database for StudySeat.
2. Add the PHP service from this repository's `main` branch. Keep the repository root as the build directory. The included Dockerfile runs PHP 8.4 and Apache.
3. In the **PHP service** variables set `DATABASE_URL` to `${{MySQL.MYSQL_URL}}`. Use the private reference. Keep database credentials out of GitHub and the phone.
4. Deploy. The startup script imports the SQL only when the database has no tables and checks all 12 tables. Look for `Ready. All 12 StudySeat tables are present.` in the logs.
5. In **Settings → Networking**, generate a domain for the PHP service. Open the HTTPS domain followed by `/studyseat/index.php`. The default request checks the subjects table. Expect `{"app":"StudySeat","status":"online"}`. Append `?action=captcha` to check the subject list and the picture code. Use the URL without the query in Classroom and in the app.
6. For the Android run instructions, see [step 7](#7-run-the-app-on-your-phone). The app accepts the API address at startup.

### Email and reminder setup on Railway

Email delivery is separate from the database check. The image uses [Brevo's HTTPS API](https://developers.brevo.com/reference/send-transac-email) because Railway Free blocks SMTP. Set `MAIL_FROM` to a verified sender and `BREVO_API_KEY` to its secret key in the PHP service variables before registering. Only the email provider receives the destination and message when the app sends an email.

Run `php /var/www/studyseat-private/setup.php admin YOUR-VERIFIED-EMAIL` from the service shell to promote a verified student account without bookings. Run `php /var/www/studyseat-private/reminders.php` from a scheduler with the same private configuration for reminder emails and expiry cleanup. The free Railway deployment alone does not schedule these jobs. Free services can sleep when idle and stop if the monthly usage allowance runs out.

## Alternative hosting with alwaysdata and Filess

This edition uses alwaysdata for the PHP website and scheduled tasks, Filess Shared Free for MySQL, and a dedicated Gmail account for verification and reminder messages. No local database or web server is needed. Keep FitLoad separate. The providers control account checks and activation.

**First milestone** — Get this response on your phone before trying to register.

```json
{"app":"StudySeat","status":"online"}
```

## 1. Create an empty database on Filess

1. Open [Filess Shared Free for MySQL](https://panel.filess.io/shared/create?engine=mysql&lng=en&tier=free). Sign up or log in. Confirm your email if prompted.
2. Choose **Shared → Free → MySQL**. Pick MySQL 8.0.16 or newer, such as 8.4 if available. Name the database studyseat. Confirm the selected plan costs zero. Do not create a paid application or a Dedicated database.
3. Wait for the database to be ready. Save the individual **host, port, database name, username and password** privately. The provider may add characters to the name. Copy its exact values.
4. Check the database connection details for TLS and the certificate authority. This code requires a certificate valid for the provided hostname. If the panel gives you a CA certificate, save it for step 4. If the chosen server cannot support verified TLS, ask Filess for a supported endpoint before adding real data.

[Free MySQL details](https://filess.io/free-mysql-hosting/) · [Connection security](https://docs.filess.io/docs/features/security-encryption/)

## 2. Create the free PHP site on alwaysdata

1. [Sign up](https://www.alwaysdata.com/en/register/), confirm your email and create a personal **Free** hosting account. A profile and a hosting account are different. Check for the actual hosting account name. Use it everywhere this guide shows ACCOUNT. Signup may request extra verification, including a card check. You do not need a paid plan.
2. In the [administration panel](https://admin.alwaysdata.com/), choose **Environment → PHP** and select PHP 8.4. The web app and the job should both use this version.
3. In **Web → Sites**, edit the site for ACCOUNT.alwaysdata.net. If it is missing, use **Add a site**. Choose type **PHP**, address **ACCOUNT.alwaysdata.net** and root directory **www** inside the account home, i.e. /home/ACCOUNT/www. Only www should be public. The API will be in a subfolder called studyseat.
4. In **Remote access → SSH/SFTP**, check the SSH username and enable password login if needed. Use a full SSH user with access to your home folder. A user restricted to SFTP will not be able to run step 5.

[PHP settings](https://help.alwaysdata.com/en/docs/web-hosting/languages/php/configuration/) · [Website setup](https://help.alwaysdata.com/en/docs/web-hosting/sites/add-a-site/)

## 3. Transfer the two folders

Extract this ZIP on your computer. On Windows open [WinSCP](https://winscp.net/eng/download.php), choose **SFTP**, use host **ssh-ACCOUNT.alwaysdata.net**, port **22**, and the SSH username and password from the hosting panel. Compare the host fingerprint with the one under Remote access before accepting the connection.

In the left pane, open **server** in the extracted project. In the right pane, open your account home **/home/ACCOUNT/**. Upload the two folders below. If www already exists, open it and add only the studyseat subfolder. Keep any unrelated files in place.

| Computer | Destination on alwaysdata |
| --- | --- |
| server/studyseat-private | /home/ACCOUNT/studyseat-private |
| server/www/studyseat | /home/ACCOUNT/www/studyseat |

The only public file in the new folder should be **www/studyseat/index.php**. The private folder sits **beside www**. Never put the private folder, SQL file, credentials, app or ZIP under www.

[Official SFTP instructions](https://help.alwaysdata.com/en/docs/web-hosting/remote-access/sftp/)

## 4. Enter the database settings on the host

On the **right side of WinSCP** open studyseat-private. Rename config.example.php to **config.php** on the host only. Open it for editing. Replace the following values, preserving the file's punctuation.

| Field | Value |
| --- | --- |
| host | Filess host name only. No protocol, port or path |
| port | Replace 0 with the assigned port number, without quotes |
| database | Exact Filess database name |
| username | Filess MySQL username |
| password | Filess MySQL password |
| ca | Leave the default CA bundle for a publicly trusted certificate. If Filess supplies a CA file, upload that file as ca.pem in the private folder and use `__DIR__.'/ca.pem'` as the PHP value. |

Use the raw password from the individual fields. Inside a single-quoted PHP value, escape an apostrophe with `\'` and a backslash with `\\`. Leave from and app_password empty for now. Save the remote file. Use private file permissions such as 600 for config.php. Keep the original template on your computer. Do not share passwords or verification codes.

## 5. Create the tables and test the website

Open Windows PowerShell. Use the SSH username from the panel. If your username equals your account name, replace both ACCOUNT placeholders below with that name.

```sh
ssh ACCOUNT@ssh-ACCOUNT.alwaysdata.net
```

Check the fingerprint. Enter your SSH password when prompted. The password will not show on screen. After you have logged into the online server, run this single command.

```sh
php ~/studyseat-private/setup.php
```

The command checks the connection and imports the included StudySeat.sql into an empty database. It skips importing if any tables already exist. Look for **Ready. All 12 StudySeat tables are present.** If the command reports an incomplete database, confirm the database name before doing anything else. Never delete a populated database to retry.

Open the following address in Chrome on your Android phone, replacing ACCOUNT.

```text
https://ACCOUNT.alwaysdata.net/studyseat/index.php
```

Check for the online response at the top of this guide. A 404 usually points to the site root or upload path. A 500 can indicate a missing config.php or a database connection issue. Check the PHP log in the hosting panel privately. If the server reports a certificate problem, check the exact host, port, CA file and TLS support with Filess. Leave certificate verification enabled.

[SSH instructions](https://help.alwaysdata.com/en/docs/web-hosting/remote-access/ssh/)

## 6. Set up mail before creating accounts

For this edition, use a **dedicated project Gmail mailbox** that you control. Use test accounts with permission. The mail code runs in PHP on the host.

1. Turn on [2-Step Verification](https://myaccount.google.com/signinoptions/two-step-verification) on the project mailbox. If available, create a [Google App Password](https://myaccount.google.com/apppasswords) named StudySeat. Some managed accounts or security configurations do not offer this option. Use an eligible dedicated account and leave your account protections on.
2. On the remote host only, edit studyseat-private/config.php again. Set **from** to that Gmail address and **app_password** to the 16-character App Password without spaces. Never enter the normal Gmail password. Restrict access to the file and revoke the App Password when you finish the demo.
3. The app sends through Gmail's encrypted SMTP service on port 465. If email fails, check the sender settings, spam folder, PHP log and whether PHP cURL supports SMTPS on your account. Registration and reminders require this working connection.

[Google App Password guidance](https://support.google.com/mail/answer/185833?hl=en) · [Gmail connection settings](https://developers.google.com/workspace/gmail/imap/imap-smtp)

## 7. Run the app on your phone

Open **app**, the folder with pubspec.yaml, in Android Studio. Connect the Android phone using a USB data cable. Enable Developer options and USB debugging, then approve your computer on the phone. Run in the Android Studio terminal on the computer, outside the SSH session.

```sh
flutter doctor
flutter pub get
flutter devices
flutter run
```

The project was tested with Flutter 3.50.4 and Dart 3.14.4. If several devices appear, use `flutter run -d DEVICE_ID` with the phone ID. At **Connect to campus**, enter the working HTTPS link from step 5. If you previously saved a different URL, sign out and use the settings icon on the login screen.

Choose **New here? Create an account**. Enter your details and the picture code. Enter the six-digit code from the email to complete registration. Repeat with a different email for a tutor and select at least one subject.

For admin access, verify a separate student account, sign out and use the command below in the online SSH session with the verified email. It only promotes a student who has no bookings. Then sign in again.

```sh
php ~/studyseat-private/setup.php admin YOUR-VERIFIED-EMAIL
```

## 8. Turn on the one-hour reminders

In alwaysdata, open **Advanced → Scheduled tasks**. Add a **Command**, replace ACCOUNT and set the interval to **every minute**. Save and enable it.

```sh
php /home/ACCOUNT/studyseat-private/reminders.php
```

Check the task log. Reserve a session more than an hour ahead. For an 11:00 slot booked at 09:45, check the tutor and student inboxes around 10:00 Beirut time. A booking made during the final hour is picked up by the next run before the start. The mail server may take additional time to deliver messages.

[Scheduled tasks](https://help.alwaysdata.com/en/docs/web-hosting/tasks/) · [Flutter Android setup](https://docs.flutter.dev/platform-integration/android/setup)

## 9. Finish the course submission

Use the [demo walkthrough](docs/Walkthrough.md) to test on the physical phone. Publish this extracted project in a separate GitHub repository, keeping config.php and any private certificate or password files out of Git. Submit **server/studyseat-private/StudySeat.sql**, the working HTTPS API link and the GitHub URL. There are no live credentials or pre-created users in the ZIP.

The free tiers have limits and inactive accounts may be suspended. Keep your own backups. The application has been checked with sample responses. The real provider accounts, TLS connection, email delivery, scheduled job and phone still require live testing.
