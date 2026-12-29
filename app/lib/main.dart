import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'auth.dart';
import 'home.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(StudySeat(api: Api()));
}

class StudySeat extends StatelessWidget {
  final Api api;
  const StudySeat({super.key, required this.api});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'StudySeat',
    theme: studyTheme(),
    home: StartPage(api),
  );
}

class StartPage extends StatefulWidget {
  final Api api;
  const StartPage(this.api, {super.key});
  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  bool loading = true, setup = false;
  String error = '';
  Api get api => widget.api;

  @override
  void initState() {
    super.initState();
    api.onExpired = () {
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() {});
      notify(context, 'Session expired. Sign in to continue.');
    };
    start();
  }

  Future<void> start() async {
    try {
      await api.restore();
      setup = api.url.isEmpty;
    } catch (e) {
      error = 'Unable to read secure storage. Unlock the phone and try again.';
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    api.onExpired = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (error.isNotEmpty) {
      return Scaffold(
        body: pageList([
          const Brand(),
          problem(error),
          actionButton('Retry', Icons.refresh, () {
            setState(() {
              loading = true;
              error = '';
            });
            start();
          }),
        ]),
      );
    }
    if (setup) return ServerPage(api, () => setState(() => setup = false));
    if (api.token == null) {
      return AuthPage(
        api,
        () => setState(() {}),
        () => setState(() => setup = true),
      );
    }
    return HomePage(api, () => setState(() {}));
  }
}

class ServerPage extends StatefulWidget {
  final Api api;
  final VoidCallback connected;
  const ServerPage(this.api, this.connected, {super.key});
  @override
  State<ServerPage> createState() => _ServerPageState();
}

class _ServerPageState extends State<ServerPage> {
  late final address = TextEditingController(text: widget.api.url);
  String error = '';
  bool busy = false;
  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  Future<void> connect() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.api.connect(address.text);
      if (mounted) widget.connected();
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
    body: pageList([
      space(20),
      const Brand(),
      space(44),
      panel(
        [
          const Icon(Icons.cloud_outlined, color: lime, size: 38),
          space(24),
          Text('Connect to campus', style: h1.copyWith(color: Colors.white)),
          space(9),
          Text(
            'Paste your online StudySeat API address. You only need to do this once.',
            style: hint.copyWith(color: mist),
          ),
        ],
        color: pine,
        padding: 24,
      ),
      space(24),
      TextField(
        controller: address,
        autocorrect: false,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(
          labelText: 'API address',
          hintText: 'https://…/studyseat/index.php',
        ),
      ),
      if (error.isNotEmpty) problem(error),
      space(16),
      actionButton(
        busy ? 'Checking…' : 'Connect',
        Icons.arrow_forward,
        busy ? null : connect,
      ),
      space(16),
      note(
        Icons.lock_outline,
        'Only use the HTTPS link from your own hosting account.',
      ),
    ]),
  );
}
