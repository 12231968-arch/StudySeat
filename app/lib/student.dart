import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'ui.dart';

class StudentPanel extends StatefulWidget {
  final Api api;
  final Data page;
  final int tab;
  final Future<void> Function() refresh;
  const StudentPanel(this.api, this.page, this.tab, this.refresh, {super.key});
  @override
  State<StudentPanel> createState() => _StudentPanelState();
}

class _StudentPanelState extends State<StudentPanel> {
  late Data fields;
  List<Data>? results;
  bool busy = false, past = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    fields = {
      'date': widget.page['now'].substring(0, 10),
      'start': '08:00',
      'end': '20:00',
    };
  }

  void changed() {
    setState(() {
      results = null;
      error = '';
    });
  }

  @override
  void didUpdateWidget(StudentPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.page != oldWidget.page && results != null && !busy) {
      results = null;
    }
  }

  Future<void> search() async {
    if (fields['subject'] == null) {
      setState(() => error = 'Choose a subject first.');
      return;
    }
    if (fields['start'].compareTo(fields['end']) >= 0) {
      setState(() => error = 'Choose a later end time.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
      results = null;
    });
    try {
      final response = await widget.api.call('search', fields);
      if (mounted) setState(() => results = items(response['slots']));
    } catch (e) {
      if (mounted) setState(() => error = explain(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> details(Data slot) async {
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => DetailsPage(widget.api, slot, widget.page['timezone']),
      ),
    );
    if (!mounted) return;
    if (done == true) {
      notify(context, 'Seat reserved. Find it in My bookings.');
      await widget.refresh();
    }
    if (mounted && widget.api.token != null) await search();
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final now = page['now'] as String;
    final mySlots = items(page['slots']);
    final upcoming = mySlots
        .where((s) => s['ends_at'].compareTo(now) > 0)
        .toList();
    final previous = mySlots
        .where((s) => s['ends_at'].compareTo(now) <= 0)
        .toList()
        .reversed
        .toList();
    if (widget.tab == 1) {
      final shown = past ? previous : upcoming;
      return pageList([
        heading(page, 'My bookings', 'Student'),
        note(
          Icons.notifications_none_rounded,
          'Email reminders arrive one hour before each session.',
        ),
        space(),
        Wrap(
          spacing: 10,
          children: [
            ChoiceChip(
              label: Text('Upcoming (${upcoming.length})'),
              selected: !past,
              selectedColor: mist,
              onSelected: (_) => setState(() => past = false),
            ),
            ChoiceChip(
              label: Text('Past (${previous.length})'),
              selected: past,
              selectedColor: mist,
              onSelected: (_) => setState(() => past = true),
            ),
          ],
        ),
        space(),
        if (shown.isEmpty)
          empty(
            past ? 'No past sessions' : 'No upcoming sessions',
            past
                ? 'Completed bookings will appear here.'
                : 'Use Find a slot to reserve a seat.',
            Icons.event_available_outlined,
          ),
        for (final s in shown)
          SlotCard(
            s,
            child: note(
              Icons.check_circle_outline,
              past
                  ? 'Completed'
                  : s['starts_at'].compareTo(now) <= 0
                  ? 'In progress'
                  : 'Your seat is reserved',
              color: green,
            ),
          ),
      ]);
    }
    final today = DateTime.parse(now);
    return pageList([
      heading(page, 'Find a study slot', 'Student'),
      if (upcoming.isNotEmpty) ...[
        panel(
          [
            Row(
              children: [
                tag(
                  upcoming.first['starts_at'].compareTo(now) <= 0
                      ? 'IN PROGRESS'
                      : 'UP NEXT',
                  color: lime,
                ),
                const Spacer(),
                const Icon(Icons.event_available_rounded, color: lime),
              ],
            ),
            space(12),
            Text(
              upcoming.first['subject'],
              style: h2.copyWith(color: Colors.white),
            ),
            space(6),
            Text(
              '${dayName(upcoming.first['starts_at'])}   ·   ${timeText(upcoming.first)}',
              style: hint.copyWith(color: mist),
            ),
            space(4),
            Text(
              "${upcoming.first['tutor']}   ·   ${upcoming.first['room']}",
              style: hint.copyWith(color: mist),
            ),
          ],
          color: pine,
          padding: 20,
        ),
        space(20),
      ],
      AbsorbPointer(
        absorbing: busy,
        child: panel([
          const Text('Your preferences', style: h2),
          space(18),
          choice(items(page['subjects']), fields['subject'], 'Subject', (id) {
            fields['subject'] = id;
            changed();
          }),
          space(9),
          Wrap(
            spacing: 9,
            children: [
              for (int i = 0; i < 2; i++)
                ChoiceChip(
                  showCheckmark: false,
                  label: Text(i == 0 ? 'Today' : 'Tomorrow'),
                  selectedColor: mist,
                  selected:
                      fields['date'] ==
                      dayCode(DateTime(today.year, today.month, today.day + i)),
                  onSelected: (_) {
                    fields['date'] = dayCode(
                      DateTime(today.year, today.month, today.day + i),
                    );
                    changed();
                  },
                ),
            ],
          ),
          space(13),
          TimeFields(fields, changed),
          space(18),
          actionButton(
            busy ? 'Searching…' : 'Find available slots',
            Icons.search_rounded,
            busy ? null : search,
          ),
          if (error.isNotEmpty) problem(error),
        ]),
      ),
      space(18),
      if (results == null && !busy)
        note(
          Icons.check_circle_outline,
          'Only sessions that fit your schedule and have seats left will appear.',
        ),
      if (results != null) ...[
        Text('Available slots (${results!.length})', style: h2),
        space(),
        if (results!.isEmpty)
          empty(
            'No matches',
            'Try a wider time window or another date.',
            Icons.calendar_month_outlined,
          ),
        for (final s in results!) SlotCard(s, onTap: () => details(s)),
      ],
    ]);
  }
}

class DetailsPage extends StatefulWidget {
  final Api api;
  final Data slot;
  final String timezone;
  const DetailsPage(this.api, this.slot, this.timezone, {super.key});
  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  bool busy = false;
  String error = '';
  Future<void> reserve() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final slot = widget.slot;
      await widget.api.call('reserve', {
        for (final key in [
          'id',
          'room_id',
          'subject_id',
          'starts_at',
          'ends_at',
        ])
          key: slot[key],
      });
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
    appBar: AppBar(title: const Text('Session details')),
    body: pageList([
      const Text('Reserve a seat', style: h1),
      space(8),
      Text('Campus time  ·  ${widget.timezone}', style: hint),
      space(20),
      SlotCard(
        widget.slot,
        child: note(
          Icons.chair_alt_outlined,
          '${widget.slot['booked']} of ${widget.slot['capacity']} seats reserved.',
        ),
      ),
      panel([
        note(
          Icons.notifications_active_outlined,
          'We’ll email you one hour before the session. For late bookings, look for the reminder shortly after booking.',
          color: pine,
        ),
      ], color: mist),
      if (error.isNotEmpty) problem(error),
      space(20),
      actionButton(
        busy ? 'Reserving…' : 'Confirm reservation',
        Icons.check_rounded,
        busy ? null : reserve,
      ),
    ]),
  );
}
