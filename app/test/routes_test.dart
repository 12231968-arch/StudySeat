import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studyseat/main.dart';
import 'package:studyseat/api.dart';

import 'sample.dart';

Future<Sample> launch(
  WidgetTester tester,
  String role, {
  bool signedIn = true,
  double width = 390,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 850));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final api = Sample(role, signedIn: signedIn);
  await tester.pumpWidget(StudySeat(api: api));
  await tester.pumpAndSettle();
  return api;
}

Future<void> tap(WidgetTester t, String text) async {
  final target = find.text(text).last;
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  test('rejects insecure API addresses before connecting', () async {
    final api = Api();
    await expectLater(
      api.connect('http://example.invalid/index.php'),
      throwsA(isA<String>()),
    );
    await expectLater(
      api.connect('https://localhost/index.php'),
      throwsA(isA<String>()),
    );
  });
  testWidgets('student searches and confirms a slot from the details page', (
    t,
  ) async {
    final api = await launch(t, 'student');
    await tap(t, 'Find available slots');
    expect(find.text('Choose a subject first.'), findsOneWidget);
    await t.tap(find.byType(DropdownButtonFormField<int>));
    await t.pumpAndSettle();
    await tap(t, 'Mobile Applications');
    await tap(t, 'Find available slots');
    expect(api.sent['search']!['subject'], 1);
    await t.drag(find.byType(ListView).first, const Offset(0, -490));
    await t.pumpAndSettle();
    await tap(t, 'View details');
    expect(find.text('0 of 3 seats reserved.'), findsOneWidget);
    await tap(t, 'Confirm reservation');
    expect(api.sent['reserve']!['id'], 2);
    await tap(t, 'My bookings');
    expect(find.text('Upcoming (2)'), findsOneWidget);
    await tap(t, 'Past (0)');
    expect(find.text('No past sessions'), findsOneWidget);
  });
  testWidgets('tutor can add a slot and see the booked student list', (
    t,
  ) async {
    final api = await launch(t, 'tutor', width: 340);
    await tap(t, 'Add availability');
    await tap(t, 'Publish slot');
    expect(find.text('Choose a subject and room.'), findsOneWidget);
    await t.tap(find.byType(DropdownButtonFormField<int>).first);
    await t.pumpAndSettle();
    await tap(t, 'Data Structures');
    await t.tap(find.byType(DropdownButtonFormField<int>).last);
    await t.pumpAndSettle();
    await tap(t, 'Library 02  ·  3 seats');
    await tap(t, 'Publish slot');
    expect(api.sent['add']!['subject'], 2);
    expect(api.sent['add']!['room'], 1);
    await tap(t, 'Booked sessions');
    expect(find.text('Rami Saleh'), findsOneWidget);
    expect(find.text('Sara Khoury'), findsOneWidget);
  });
  testWidgets('tutor edits and confirms removal only on a free slot', (
    t,
  ) async {
    final api = await launch(t, 'tutor');
    expect(find.text('Booked sessions are locked.'), findsOneWidget);
    await t.drag(find.byType(ListView).first, const Offset(0, -510));
    await t.pumpAndSettle();
    await tap(t, 'Edit');
    await tap(t, 'Save changes');
    expect(api.sent['edit']!['id'], 2);
    await t.drag(find.byType(ListView).first, const Offset(0, -510));
    await t.pumpAndSettle();
    await tap(t, 'Remove');
    await tap(t, 'Keep');
    expect(api.sent.containsKey('delete'), false);
    await tap(t, 'Remove');
    await tap(t, 'Remove');
    expect(api.sent['delete']!['id'], 2);
  });
  testWidgets(
    'admin opens directory, filters history and switches chart metric',
    (t) async {
      await launch(t, 'admin', width: 360);
      await tap(t, 'Maya Daher');
      expect(find.text('10:00 – 11:00'), findsOneWidget);
      await tap(t, 'History');
      await t.enterText(find.byType(TextField), 'Library 02');
      await t.pumpAndSettle();
      expect(find.text('Rami Saleh'), findsOneWidget);
      await tap(t, 'Past');
      expect(find.text('No matching reservations'), findsOneWidget);
      await tap(t, 'Top helpers');
      expect(find.text('18'), findsOneWidget);
      await tap(t, 'Sessions');
      expect(find.text('12'), findsOneWidget);
      expect(
        t.getTopLeft(find.text('Omar Nasser')).dy,
        lessThan(t.getTopLeft(find.text('Maya Daher')).dy),
      );
    },
  );
  testWidgets('sign in requires CAPTCHA and sign out clears the session', (
    t,
  ) async {
    final api = await launch(t, 'student', signedIn: false);
    await t.enterText(find.byType(TextField).at(0), 'student@example.org');
    await t.enterText(find.byType(TextField).at(1), 'sample-pass');
    await tap(t, 'Sign in');
    expect(api.log, isNot(contains('login')));
    await t.enterText(find.byType(TextField).at(2), '3FT2Y');
    await tap(t, 'Sign in');
    expect(api.sent['login']!['answer'], '3FT2Y');
    expect(find.text('Find a study slot'), findsOneWidget);
    await t.tap(find.byTooltip('Sign out'));
    await t.pumpAndSettle();
    expect(api.token, isNull);
    expect(find.text('Welcome back'), findsOneWidget);
  });
  testWidgets('registration asks for the email code before creating a tutor', (
    t,
  ) async {
    final api = await launch(t, 'student', signedIn: false);
    await tap(t, 'New here? Create an account');
    await tap(t, 'Peer tutor');
    await tap(t, 'Data Structures');
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), 'Maya Daher');
    await t.enterText(fields.at(1), 'tutor@example.org');
    await t.enterText(fields.at(2), 'test-password');
    await t.drag(find.byType(ListView).first, const Offset(0, -310));
    await t.pumpAndSettle();
    await t.enterText(fields.last, '3FT2Y');
    await tap(t, 'Send email code');
    expect(api.log, contains('sendCode'));
    expect(api.log, isNot(contains('register')));
    await t.enterText(fields.first, '123456');
    await tap(t, 'Verify & create account');
    expect(api.sent['register']!['subjects'], [2]);
    expect(api.sent['register']!['verificationId'], 'testCode');
    expect(find.text('My availability'), findsOneWidget);
  });
}
