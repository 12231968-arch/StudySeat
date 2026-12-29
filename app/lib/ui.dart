import 'package:material_ui/material_ui.dart';

import 'api.dart';

const ink = Color(0xff122e30);
const green = Color(0xff00695d);
const pine = Color(0xff0a443f);
const mist = Color(0xffe1f4ec);
const lime = Color(0xffddfa84);
const paper = Color(0xfff5f7f4);
const border = Color(0xffdce5e1);
const muted = Color(0xff556c69);
const peach = Color(0xffffe8d6);
const h1 = TextStyle(
  color: ink,
  fontWeight: FontWeight.w800,
  fontSize: 29,
  letterSpacing: -1.1,
  height: 1.15,
);
const h2 = TextStyle(
  color: ink,
  fontWeight: FontWeight.w700,
  fontSize: 19,
  letterSpacing: -.4,
);
const hint = TextStyle(color: muted, height: 1.45, fontSize: 14);
const overline = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.5,
  color: green,
);

ThemeData studyTheme() {
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: border),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: green).copyWith(
      primary: green,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
    ),
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      labelStyle: hint,
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: green,
        foregroundColor: Colors.white,
        minimumSize: const Size(50, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: mist,
      height: 71,
    ),
  );
}

SizedBox space([double height = 14]) => SizedBox(height: height);

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 37,
        height: 37,
        decoration: BoxDecoration(
          color: pine,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.auto_stories_rounded, color: lime, size: 23),
      ),
      const SizedBox(width: 9),
      const Text(
        'StudySeat',
        style: TextStyle(
          color: ink,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -.9,
        ),
      ),
    ],
  );
}

Widget panel(
  List<Widget> children, {
  Color color = Colors.white,
  double padding = 17,
}) => Container(
  width: double.infinity,
  padding: EdgeInsets.all(padding),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(21),
    border: color == Colors.white ? Border.all(color: border) : null,
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: children,
  ),
);

Widget tag(String text, {Color color = mist}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(10),
  ),
  child: Text(
    text,
    style: const TextStyle(
      color: pine,
      fontWeight: FontWeight.w700,
      fontSize: 12,
    ),
  ),
);

Widget note(IconData icon, String text, {Color color = muted}) => Row(
  children: [
    Icon(icon, size: 18, color: color),
    const SizedBox(width: 8),
    Expanded(
      child: Text(text, style: hint.copyWith(color: color)),
    ),
  ],
);

Widget problem(String error) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 12),
  child: note(
    Icons.error_outline_rounded,
    error,
    color: const Color(0xff9b3022),
  ),
);

Widget actionButton(String text, IconData icon, VoidCallback? action) =>
    SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: action,
        icon: Icon(icon, size: 20),
        label: Text(text),
      ),
    );

Widget empty(String title, String detail, IconData icon) => panel([
  Icon(icon, size: 30, color: green),
  space(12),
  Text(title, style: h2),
  space(4),
  Text(detail, style: hint),
]);

String two(int n) => n.toString().padLeft(2, '0');
String dayCode(DateTime date) =>
    '${date.year}-${two(date.month)}-${two(date.day)}';
String hour(String value) => value.substring(11, 16);
String dayName(String value) {
  final date = DateTime.parse(value);
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

String timeText(Data s) => '${hour(s['starts_at'])} – ${hour(s['ends_at'])}';

class SlotCard extends StatelessWidget {
  final Data slot;
  final Widget? child;
  final VoidCallback? onTap;
  const SlotCard(this.slot, {this.child, this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final free = slot['capacity'] - slot['booked'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        timeText(slot),
                        style: h2.copyWith(color: green, fontSize: 17),
                      ),
                    ),
                    tag(
                      free == 0 ? 'Full' : '$free of ${slot['capacity']} free',
                      color: free <= 1 ? peach : mist,
                    ),
                  ],
                ),
                space(5),
                Text(dayName(slot['starts_at']), style: hint),
                space(12),
                Text(slot['subject'], style: h2),
                space(6),
                note(Icons.person_outline_rounded, slot['tutor']),
                space(5),
                note(Icons.meeting_room_outlined, slot['room']),
                if (child != null) ...[
                  const Divider(height: 24, color: border),
                  child!,
                ],
                if (onTap != null) ...[
                  space(10),
                  const Row(
                    children: [
                      Text(
                        'View details',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: green,
                        ),
                      ),
                      Spacer(),
                      Icon(Icons.arrow_forward_rounded, color: green, size: 20),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget pageList(List<Widget> children) => SafeArea(
  child: Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 580),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 34),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: children,
      ),
    ),
  ),
);

void notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Widget choice(
  List<Data> values,
  int? value,
  String label,
  ValueChanged<int?> change, {
  bool rooms = false,
}) => DropdownButtonFormField<int>(
  key: ValueKey('$label-$value'),
  initialValue: value,
  isExpanded: true,
  decoration: InputDecoration(labelText: label),
  items: [
    for (final v in values)
      DropdownMenuItem<int>(
        value: v['id'],
        child: Text(
          rooms ? '${v['name']}  ·  ${v['capacity']} seats' : v['name'],
          overflow: TextOverflow.ellipsis,
        ),
      ),
  ],
  onChanged: change,
);

class TimeFields extends StatelessWidget {
  final Data fields;
  final VoidCallback onChange;
  const TimeFields(this.fields, this.onChange, {super.key});

  @override
  Widget build(BuildContext context) {
    Widget pick(
      String label,
      String value,
      IconData icon,
      VoidCallback onTap,
    ) => InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 15,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: green),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    Future<void> time(String key) async {
      final parts = fields[key].toString().split(':');
      final result = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        ),
      );
      if (result != null && context.mounted) {
        fields[key] = '${two(result.hour)}:${two(result.minute)}';
        onChange();
      }
    }

    final date = DateTime.parse(fields['date']);
    return Column(
      children: [
        pick(
          'Date',
          dayName(fields['date']),
          Icons.calendar_today_outlined,
          () async {
            final result = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (result != null && context.mounted) {
              fields['date'] = dayCode(result);
              onChange();
            }
          },
        ),
        space(16),
        Row(
          children: [
            Expanded(
              child: pick(
                'From',
                fields['start'],
                Icons.schedule,
                () => time('start'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: pick(
                'Until',
                fields['end'],
                Icons.schedule,
                () => time('end'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

Widget heading(Data page, String title, String label) {
  final user = page['user'];
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$label   /   ${user['full_name']}'.toUpperCase(),
        style: overline,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      space(7),
      Text(title, style: h1),
      space(6),
      Text('Campus time  ·  ${page['timezone']}', style: hint),
      space(21),
    ],
  );
}
