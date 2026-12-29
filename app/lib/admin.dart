import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'ui.dart';

class AdminPanel extends StatefulWidget {
  final Data page;
  final int tab;
  const AdminPanel(this.page, this.tab, {super.key});
  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  String keyword = '', status = 'All', metric = 'helped';
  String? date;
  Data get page => widget.page;
  List<Data> get slots => items(page['slots']);
  String get now => page['now'];

  Widget directory() {
    final tutors = items(page['tutors']);
    return pageList([
      heading(page, 'Tutor directory', 'Admin'),
      if (tutors.isEmpty)
        empty(
          'No tutors yet',
          'Registered peer tutors will appear here.',
          Icons.school_outlined,
        ),
      for (final t in tutors) tutorEntry(t),
    ]);
  }

  Widget tutorEntry(Data tutor) {
    final future = slots
        .where(
          (s) =>
              s['tutor_id'] == tutor['id'] && s['ends_at'].compareTo(now) > 0,
        )
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: panel([
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          leading: CircleAvatar(
            backgroundColor: mist,
            foregroundColor: green,
            child: Text(
              tutor['full_name'].toString().characters.first.toUpperCase(),
            ),
          ),
          title: Text(tutor['full_name'], style: h2),
          subtitle: Text(tutor['subjects'] ?? '', style: hint),
          children: [
            if (future.isEmpty) const Text('No upcoming slots', style: hint),
            for (final s in future) SlotCard(s),
          ],
        ),
        space(5),
        tag(
          '${future.length} upcoming  ·  ${future.where((s) => s['booked'] < s['capacity'] && s['starts_at'].compareTo(now) > 0).length} with space',
        ),
      ]),
    );
  }

  Widget history() {
    final byId = {for (final slot in slots) slot['id']: slot};
    final shown = <Widget>[];
    for (final record in items(page['history'])) {
      final slot = byId[record['slot_id']]!;
      final past = slot['ends_at'].compareTo(now) <= 0;
      final text =
          "${slot['subject']} ${slot['room']} ${record['full_name']} ${slot['tutor']}"
              .toLowerCase();
      if (!text.contains(keyword.toLowerCase().trim())) continue;
      if (date != null && !slot['starts_at'].startsWith(date!)) continue;
      if ((status == 'Past' && !past) || (status == 'Active' && past)) continue;
      shown.add(
        SlotCard(
          slot,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tag(past ? 'Past' : 'Active', color: past ? paper : mist),
              space(8),
              note(Icons.school_outlined, record['full_name'], color: ink),
            ],
          ),
        ),
      );
    }
    return pageList([
      heading(page, 'Reservation history', 'Admin'),
      TextField(
        controller: searchText,
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: 'Subject, room or name',
        ),
        onChanged: (v) => setState(() => keyword = v),
      ),
      space(8),
      Wrap(
        spacing: 8,
        children: [
          for (final option in ['All', 'Active', 'Past'])
            ChoiceChip(
              label: Text(option),
              showCheckmark: false,
              selected: status == option,
              selectedColor: mist,
              onSelected: (_) => setState(() => status = option),
            ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: () async {
                final result = await showDatePicker(
                  context: context,
                  initialDate: DateTime.parse(date ?? now),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (result != null && mounted) {
                  setState(() => date = dayCode(result));
                }
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 17),
              label: Text(date == null ? 'Filter by date' : dayName(date!)),
            ),
          ),
          if (date != null)
            IconButton(
              tooltip: 'Clear date',
              onPressed: () => setState(() => date = null),
              icon: const Icon(Icons.close),
            ),
        ],
      ),
      space(10),
      if (shown.isEmpty)
        empty(
          'No matching reservations',
          'Try clearing your filters.',
          Icons.history_rounded,
        ),
      ...shown,
    ]);
  }

  final searchText = TextEditingController();
  @override
  void dispose() {
    searchText.dispose();
    super.dispose();
  }

  Widget chart() {
    final helpers = items(page['helpers']);
    helpers.sort((a, b) {
      final order = b[metric].compareTo(a[metric]);
      return order == 0 ? a['full_name'].compareTo(b['full_name']) : order;
    });
    final maximum = helpers.isEmpty ? 0 : helpers.first[metric] as int;
    return pageList([
      heading(page, 'Top helpers', 'Admin'),
      panel(
        [
          tag('COMPLETED SESSIONS', color: lime),
          space(16),
          Text(
            metric == 'helped' ? 'Seats booked' : 'Sessions taught',
            style: h1.copyWith(color: Colors.white, fontSize: 25),
          ),
          space(6),
          Text(
            metric == 'helped'
                ? 'Each reservation counts once. A group of three counts as three.'
                : 'Each booked session counts once, regardless of group size.',
            style: hint.copyWith(color: mist),
          ),
        ],
        color: pine,
        padding: 20,
      ),
      space(),
      Wrap(
        spacing: 8,
        children: [
          for (final m in ['helped', 'sessions'])
            ChoiceChip(
              label: Text(m == 'helped' ? 'Reservations' : 'Sessions'),
              selected: metric == m,
              selectedColor: mist,
              onSelected: (_) => setState(() => metric = m),
            ),
        ],
      ),
      space(),
      if (maximum == 0)
        empty(
          'No completed bookings yet',
          'The ranking updates when a booked session ends.',
          Icons.insights_outlined,
        )
      else
        panel([
          const Text('Tutor ranking', style: h2),
          space(8),
          for (int i = 0; i < helpers.length; i++) ...[
            space(16),
            Row(
              children: [
                Text(two(i + 1), style: overline),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    helpers[i]['full_name'],
                    style: const TextStyle(
                      fontSize: 16,
                      color: ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text('${helpers[i][metric]}', style: h2),
              ],
            ),
            space(8),
            LinearProgressIndicator(
              value: helpers[i][metric] / maximum,
              minHeight: 11,
              backgroundColor: paper,
              color: i == 0 ? green : const Color(0xff66ad98),
              borderRadius: BorderRadius.circular(6),
            ),
          ],
          space(10),
        ]),
      space(),
      note(
        Icons.info_outline,
        'Counts are based on bookings that have ended. Attendance is not tracked.',
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tab == 0) return directory();
    if (widget.tab == 1) return history();
    return chart();
  }
}
