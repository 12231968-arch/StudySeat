# Explaining StudySeat in class

## What happens when a student books

Suppose Maya offers Mobile Applications in Library 02 from 10:00 to 11:00. The room has three student seats. Rami searches for the subject from 09:00 to 12:00. If two people have booked, the card shows one seat free. Rami taps the card, reviews the room and tutor, then confirms.

The phone sends the slot ID, subject, room and times to PHP. The server reads the saved session to identify Rami. It checks the current slot against the one Rami saw, counts the bookings and compares his existing schedule. If everything is valid, it inserts a reservation. Flutter then refreshes My bookings.

## Where to look in the source

| Course topic | File or function | What to point out |
| --- | --- | --- |
| Dart collections and functions | app/lib/api.dart | A Data value is a map. The items function converts JSON arrays into lists. |
| Stateful widgets and controllers | app/lib/auth.dart | TextEditingController reads an input. setState switches between sign-in, registration and verification. dispose releases the controllers. |
| Navigation | app/lib/student.dart | Navigator.push opens session details. Navigator.pop returns a successful reservation to the previous page. |
| Custom widgets and lists | app/lib/ui.dart | SlotCard displays a session. TimeFields is shared by the search and tutor forms. |
| Role selection | app/lib/home.dart | The server supplies the role after login. The app shows the corresponding panel and PHP checks permissions again. |
| Insert, update and delete | app/lib/tutor.dart and server/studyseat-private/schedule.php | Follow Add availability, Edit and Remove to changeSchedule. |
| Charts | app/lib/admin.dart | A bar's value is the tutor count divided by the highest count. An empty state handles a zero maximum. |
| REST and online MySQL | server/www/studyseat/index.php and server/studyseat-private/database.php | The endpoint chooses an action. PDO sends the SQL and its values separately. The phone never knows the database password. |
| Encrypted session data | app/lib/api.dart and server/studyseat-private/auth.php | The phone stores a random token in secure storage. The database stores a hash with a 24-hour expiry. Successful logout deletes that session. |
| Reminders | server/studyseat-private/reminders.php | The hosted job checks the next hour, sends mail to students and tutors and records successful submissions. |

## Three design decisions to explain

**Overlap.** Two sessions conflict when the first starts before the second ends and the second starts before the first ends. The strict comparisons allow a session ending at 11:00 and another starting at 11:00. All times use the same campus clock. A session must start and end within one day and fit completely inside the student's search window.

**Capacity.** One room can have only one slot during a given time. Multiple students can reserve that same slot up to the number of student seats. The tutor is separate from this count. When both Rami and Sara try to claim the last seat, one PHP request briefly locks a single MySQL row. The next request waits, reads the updated count and gets a full-room message. This simple design serializes schedule changes for a small class app. It requires InnoDB and all schedule changes must go through the API.

**Ranking.** A completed session with three reservations counts as three in Reservations and one in Sessions. The system measures booked help after the end time. It does not verify attendance. Email was chosen for one-hour reminders because the specification leaves the delivery channel open. No push notification service is used.

## Physical-phone rehearsal

Use separate verified accounts on your own hosted test database. Allow time before class for one booked session to end so there is a real chart entry.

1. Sign in as the tutor. Select a subject and add a future one-hour slot in Library 01, which has one seat. Edit the start time. Add a second non-overlapping slot and remove it.
2. Try to add a slot halfway through the first one in a different room. The tutor conflict message should appear. With another tutor, try the same time in the original room to check the room rule.
3. Sign in as a student. Search for the subject and date, choose a time window that includes the entire slot, review the tutor and seat count and reserve it. Close and reopen the app. Check My bookings.
4. Check that a second student cannot find the full slot. To check a student conflict independently, have a second tutor offer a different room at the same time. The booked student should not see that new slot. A free student should see it.
5. Return to the tutor panel. The slot is locked and the student's name appears in Booked sessions. For a group test, use Library 02 and two students. Check that the tutor receives a single reminder for that group.
6. For a real reminder check, make a reservation over 60 minutes before the start, for example at 09:50 for 11:00. With a one-minute schedule, the job should queue both emails around 10:00. Check both inboxes and the hosted job log.
7. As admin, expand the tutor directory and filter History by date, subject or room. After the booked session ends, refresh and compare the two chart views.
8. Log out. Confirm that reopening the app asks for a new sign-in and CAPTCHA. Test expiry separately with a session older than 24 hours.

## Verification boundary

Flutter analysis and seven automated tests passed in the development workspace. The tests in app/test use sample responses and cover the role screens, registration, sign-in, sign-out, booking and tutor edits. The PHP files passed syntax checks and the 28 standalone rule checks passed. The schema was parsed as MySQL SQL. No local database or web server was used.

To repeat the code checks from the project root, use PHP with GD and the Flutter SDK.

```sh
php checks/rules.php
cd app
flutter pub get
flutter analyze
flutter test
```

The hosted MySQL import, simultaneous booking behavior on the host, real email delivery, device storage, Android and iOS builds and physical-phone demonstration need live verification. The first-run API screen needs your real hosted URL.
