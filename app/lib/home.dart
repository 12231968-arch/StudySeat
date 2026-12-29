import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'ui.dart';
import 'student.dart';
import 'tutor.dart';
import 'admin.dart';

class HomePage extends StatefulWidget {
  final Api api;
  final VoidCallback signedOut;
  const HomePage(this.api, this.signedOut, {super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Data? page;
  String error = '';
  bool loading = false;
  int tab = 0;
  Timer? expiry;
  Api get api => widget.api;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    expiry?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final result = await api.call('dashboard');
      if (!mounted) return;
      expiry?.cancel();
      expiry = Timer(
        Duration(seconds: result['user']['seconds_left']),
        () async {
          await api.clearSession();
          if (mounted) api.onExpired?.call();
        },
      );
      setState(() => page = result);
    } catch (e) {
      if (mounted) setState(() => error = explain(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() async {
    try {
      await api.call('logout', {});
    } catch (e) {
      if (mounted && api.token != null) {
        notify(
          context,
          'Signed out on this phone. The server session will expire automatically.',
        );
      }
    }
    await api.clearSession();
    if (mounted) widget.signedOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = page?['user'];
    final role = user?['role'];
    final student = role == 'student', tutor = role == 'tutor';
    final tabs = student
        ? const [
            NavigationDestination(
              icon: Icon(Icons.search_rounded),
              label: 'Find a slot',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_available_outlined),
              label: 'My bookings',
            ),
          ]
        : tutor
        ? const [
            NavigationDestination(
              icon: Icon(Icons.edit_calendar_outlined),
              label: 'Availability',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              label: 'Booked sessions',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              label: 'Tutors',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_rounded),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Top helpers',
            ),
          ];
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(fit: BoxFit.scaleDown, child: Brand()),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loading ? null : refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      bottomNavigationBar: page == null
          ? null
          : NavigationBar(
              destinations: tabs,
              selectedIndex: tab,
              onDestinationSelected: (i) {
                if (i != tab) {
                  setState(() => tab = i);
                  refresh();
                }
              },
            ),
      body: Column(
        children: [
          if (loading) const LinearProgressIndicator(),
          if (error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(child: problem(error)),
                  TextButton(onPressed: refresh, child: const Text('Retry')),
                ],
              ),
            ),
          if (page != null)
            Expanded(
              child: student
                  ? StudentPanel(api, page!, tab, refresh)
                  : tutor
                  ? TutorPanel(api, page!, tab, refresh)
                  : AdminPanel(page!, tab),
            ),
        ],
      ),
    );
  }
}
