// Test inputs only. The installed app always uses HTTPS and the hosted API.
import 'package:studyseat/api.dart';

class Sample extends Api {
  String role;
  final bool signedIn;
  final log = <String>[];
  final sent = <String, Data>{};
  Sample(this.role, {this.signedIn = true});

  final subjects = [
    {'id': 1, 'name': 'Mobile Applications'},
    {'id': 2, 'name': 'Data Structures'},
  ];
  final firstSlot = <String, dynamic>{
    'id': 1,
    'starts_at': '2027-01-12 10:00:00',
    'ends_at': '2027-01-12 11:00:00',
    'subject': 'Mobile Applications',
    'subject_id': 1,
    'tutor_id': 2,
    'tutor': 'Maya Daher',
    'room': 'Library 02',
    'room_id': 1,
    'capacity': 3,
    'booked': 2,
  };
  @override
  Future<void> restore() async {
    token = signedIn ? 'test' : null;
    url = 'https://example.invalid/studyseat/index.php';
  }

  @override
  Future<void> remember(String value) async {
    token = value;
  }

  @override
  Future<void> clearSession() async {
    token = null;
  }

  @override
  Future<Data> call(String action, [Data? body]) async {
    log.add(action);
    if (body != null) sent[action] = body;
    final offer = {
      ...firstSlot,
      'id': 2,
      'starts_at': '2027-01-12 14:00:00',
      'ends_at': '2027-01-12 15:00:00',
      'booked': 0,
    };
    if (action == 'search') {
      return {
        'slots': log.contains('reserve') ? [] : [offer],
      };
    }
    if (action == 'captcha') {
      return {
        'subjects': subjects,
        'id': 'test',
        'image': 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      };
    }
    if (action == 'sendCode') return {'verificationId': 'testCode'};
    if (action == 'login' || action == 'register') {
      role = body?['role'] ?? role;
      return {'token': 'sample'};
    }
    if (action == 'dashboard') {
      return {
        'user': {
          'id': 1,
          'role': role,
          'full_name': role == 'tutor'
              ? 'Maya Daher'
              : role == 'admin'
              ? 'Ali Karam'
              : 'Rami Saleh',
          'seconds_left': 86000,
        },
        'timezone': 'Asia/Beirut',
        'now': '2027-01-12 08:30:00',
        'subjects': subjects,
        'rooms': [
          {'id': 1, 'name': 'Library 02', 'capacity': 3},
        ],
        'slots': [
          firstSlot,
          if (role != 'student' || log.contains('reserve')) offer,
        ],
        'students': [
          {'slot_id': 1, 'full_name': 'Rami Saleh'},
          {'slot_id': 1, 'full_name': 'Sara Khoury'},
        ],
        'history': [
          {'slot_id': 1, 'full_name': 'Rami Saleh'},
        ],
        'tutors': [
          {
            'id': 2,
            'full_name': 'Maya Daher',
            'subjects': 'Mobile Applications, Data Structures',
          },
        ],
        'helpers': [
          {'full_name': 'Maya Daher', 'helped': 18, 'sessions': 9},
          {'full_name': 'Omar Nasser', 'helped': 14, 'sessions': 12},
          {'full_name': 'Lina Saad', 'helped': 10, 'sessions': 6},
          {'full_name': 'Jad Mansour', 'helped': 7, 'sessions': 4},
        ],
      };
    }
    return {'ok': true};
  }
}
