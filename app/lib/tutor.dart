import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'ui.dart';

class TutorPanel extends StatefulWidget {
  final Api api;
  final Data page;
  final int tab;
  final Future<void> Function() refresh;
  const TutorPanel(this.api, this.page, this.tab, this.refresh, {super.key});
  @override
  State<TutorPanel> createState() => _TutorPanelState();
}

class _TutorPanelState extends State<TutorPanel> {
  bool past = false;
  Future<void> edit([Data? slot]) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditSlot(widget.api, widget.page, slot),
      ),
    );
    if (result == true && mounted) {
      notify(context, slot == null ? 'Availability added.' : 'Changes saved.');
      await widget.refresh();
    }
  }

  Future<void> remove(Data slot) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this slot?'),
        content: Text(
          "${slot['subject']}\n${dayName(slot['starts_at'])}  ·  ${timeText(slot)}",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (answer != true || !mounted) return;
    try {
      await widget.api.call('delete', {'id': slot['id']});
      if (mounted) {
        notify(context, 'Availability removed.');
        await widget.refresh();
      }
    } catch (e) {
      if (mounted) notify(context, explain(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final all = items(page['slots']);
    final booked = widget.tab == 1;
    final now = page['now'] as String;
    final future = all.where((s) => s['ends_at'].compareTo(now) > 0).toList();
    final active = future.where((s) => s['booked'] > 0).toList();
    final previous = all
        .where((s) => s['booked'] > 0 && s['ends_at'].compareTo(now) <= 0)
        .toList()
        .reversed
        .toList();
    final shown = booked ? (past ? previous : active) : future;
    return pageList([
      heading(
        page,
        booked ? 'Booked sessions' : 'My availability',
        'Peer tutor',
      ),
      if (!booked) ...[
        panel(
          [
            Row(
              children: [
                Expanded(child: stat(future.length, 'Upcoming slots')),
                Expanded(child: stat(active.length, 'With bookings')),
                const Icon(Icons.menu_book_outlined, size: 36, color: lime),
              ],
            ),
            space(18),
            Text(
              items(page['subjects']).map((s) => s['name']).join('   ·   '),
              style: hint.copyWith(color: mist),
            ),
          ],
          color: pine,
          padding: 20,
        ),
        space(15),
        actionButton('Add availability', Icons.add_rounded, () => edit()),
        space(22),
        const Text('Upcoming slots', style: h2),
        space(12),
      ] else ...[
        note(
          Icons.notifications_none_rounded,
          'You’ll receive one email reminder per booked session, even for a group.',
        ),
        space(),
        Wrap(
          spacing: 9,
          children: [
            ChoiceChip(
              label: Text('Upcoming (${active.length})'),
              selected: !past,
              onSelected: (_) => setState(() => past = false),
              selectedColor: mist,
            ),
            ChoiceChip(
              label: Text('Past (${previous.length})'),
              selected: past,
              onSelected: (_) => setState(() => past = true),
              selectedColor: mist,
            ),
          ],
        ),
        space(),
      ],
      if (shown.isEmpty)
        empty(
          booked ? 'No bookings here' : 'Your schedule is open',
          booked
              ? 'Sessions with reservations appear here.'
              : 'Choose a subject, room and time to offer your first slot.',
          Icons.event_note_outlined,
        ),
      for (final s in shown)
        SlotCard(
          s,
          child: booked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('STUDENTS', style: overline),
                    space(6),
                    for (final student in items(page['students']))
                      if (student['slot_id'] == s['id'])
                        note(
                          Icons.account_circle_outlined,
                          student['full_name'],
                          color: ink,
                        ),
                  ],
                )
              : s['booked'] > 0 || s['starts_at'].compareTo(now) <= 0
              ? note(
                  Icons.lock_outline,
                  s['booked'] > 0
                      ? 'Booked sessions are locked.'
                      : 'This slot has started.',
                )
              : Wrap(
                  spacing: 12,
                  children: [
                    TextButton.icon(
                      onPressed: () => edit(s),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                    ),
                    TextButton.icon(
                      onPressed: () => remove(s),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remove'),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xffa23a2c),
                      ),
                    ),
                  ],
                ),
        ),
    ]);
  }

  Widget stat(int count, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$count', style: h1.copyWith(color: lime, fontSize: 32)),
      Text(label, style: hint.copyWith(color: Colors.white, fontSize: 13)),
    ],
  );
}

class EditSlot extends StatefulWidget {
  final Api api;
  final Data page;
  final Data? slot;
  const EditSlot(this.api, this.page, this.slot, {super.key});
  @override
  State<EditSlot> createState() => _EditSlotState();
}

class _EditSlotState extends State<EditSlot> {
  late final Data fields;
  bool busy = false;
  String error = '';
  @override
  void initState() {
    super.initState();
    final s = widget.slot;
    final now = DateTime.parse(widget.page['now']);
    fields = s == null
        ? {
            'date': dayCode(DateTime(now.year, now.month, now.day + 1)),
            'start': '10:00',
            'end': '11:00',
          }
        : {
            'id': s['id'],
            'subject': s['subject_id'],
            'room': s['room_id'],
            'date': s['starts_at'].substring(0, 10),
            'start': hour(s['starts_at']),
            'end': hour(s['ends_at']),
          };
  }

  Future<void> save() async {
    if (fields['subject'] == null || fields['room'] == null) {
      setState(() => error = 'Choose a subject and room.');
      return;
    }
    if (fields['start'].compareTo(fields['end']) >= 0) {
      setState(() => error = 'Choose an end time after the start time.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.api.call(widget.slot == null ? 'add' : 'edit', fields);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = explain(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.slot == null ? 'Add availability' : 'Edit availability',
      ),
    ),
    body: pageList([
      const Text('Session details', style: h1),
      space(8),
      Text('Campus time  ·  ${widget.page['timezone']}', style: hint),
      space(23),
      panel([
        choice(
          items(widget.page['subjects']),
          fields['subject'],
          'Subject',
          (id) => setState(() => fields['subject'] = id),
        ),
        space(20),
        choice(
          items(widget.page['rooms']),
          fields['room'],
          'Room',
          (id) => setState(() => fields['room'] = id),
          rooms: true,
        ),
        space(20),
        TimeFields(fields, () => setState(() => error = '')),
      ]),
      space(18),
      note(
        Icons.info_outline,
        'You can edit or remove a slot until the first reservation or the start time.',
      ),
      if (error.isNotEmpty) problem(error),
      space(22),
      actionButton(
        busy
            ? 'Saving…'
            : widget.slot == null
            ? 'Publish slot'
            : 'Save changes',
        Icons.check_rounded,
        busy ? null : save,
      ),
    ]),
  );
}
