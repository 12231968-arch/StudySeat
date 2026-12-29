import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'ui.dart';

class AuthPage extends StatefulWidget {
  final Api api;
  final VoidCallback signedIn, changeServer;
  const AuthPage(this.api, this.signedIn, this.changeServer, {super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      answer = TextEditingController(),
      code = TextEditingController();
  final List<int> selected = [];
  Data? picture;
  String role = 'student', error = '', verification = '';
  bool signup = false, busy = false, hide = true;
  bool get verifying => verification.isNotEmpty;
  @override
  void initState() {
    super.initState();
    loadPicture();
  }

  @override
  void dispose() {
    for (final c in [name, email, password, answer, code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> loadPicture([String message = '']) async {
    setState(() {
      busy = true;
      picture = null;
      answer.clear();
      error = message;
    });
    try {
      final result = await widget.api.call('captcha');
      if (mounted) setState(() => picture = result);
    } catch (e) {
      if (mounted) setState(() => error = explain(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    FocusScope.of(context).unfocus();
    if (busy || picture == null) return;
    final address = email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      setState(() => error = 'Enter a valid email address.');
      return;
    }
    if (password.text.isEmpty ||
        (signup && (name.text.trim().isEmpty || password.text.length < 8))) {
      setState(
        () => error = signup
            ? 'Enter a name and a password with at least 8 characters.'
            : 'Enter your password.',
      );
      return;
    }
    if (signup && role == 'tutor' && selected.isEmpty) {
      setState(() => error = 'Choose at least one subject you can teach.');
      return;
    }
    if (verifying ? code.text.trim().length != 6 : answer.text.trim().isEmpty) {
      setState(
        () => error = verifying
            ? 'Enter the six digits sent to your email.'
            : 'Type the letters and numbers in the picture.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final challenge = {
        'email': address,
        'captchaId': picture!['id'],
        'answer': answer.text.trim(),
      };
      if (signup && !verifying) {
        final result = await widget.api.call('sendCode', challenge);
        if (mounted) setState(() => verification = result['verificationId']);
        return;
      }
      final result = signup
          ? await widget.api.call('register', {
              'name': name.text.trim(),
              'email': address,
              'password': password.text,
              'role': role,
              'subjects': selected,
              'verificationId': verification,
              'code': code.text.trim(),
            })
          : await widget.api.call('login', {
              ...challenge,
              'password': password.text,
            });
      await widget.api.remember(result['token']);
      if (mounted) widget.signedIn();
    } catch (e) {
      if (!mounted) return;
      if (verifying) {
        setState(() => error = explain(e));
      } else {
        await loadPicture(explain(e));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void reset(bool create) {
    setState(() {
      signup = create;
      verification = '';
      code.clear();
      hide = true;
    });
    loadPicture();
  }

  @override
  Widget build(BuildContext context) {
    final title = verifying
        ? 'Check your email'
        : signup
        ? 'Join StudySeat'
        : 'Welcome back';
    return Scaffold(
      body: pageList([
        Row(
          children: [
            const Brand(),
            const Spacer(),
            if (Api.preset.isEmpty)
              IconButton(
                tooltip: 'Change server',
                onPressed: busy ? null : widget.changeServer,
                icon: const Icon(Icons.settings_outlined, color: muted),
              ),
          ],
        ),
        space(25),
        panel(
          [
            Row(
              children: [
                tag('PEER TUTORING', color: lime),
                const Spacer(),
                Icon(
                  verifying
                      ? Icons.mark_email_unread_outlined
                      : Icons.school_outlined,
                  color: lime,
                  size: 30,
                ),
              ],
            ),
            space(22),
            Text(title, style: h1.copyWith(color: Colors.white)),
            space(6),
            Text(
              verifying
                  ? 'Enter the code sent to ${email.text.trim()}. It expires in 10 minutes.'
                  : signup
                  ? 'Find a study partner or offer your time as a tutor.'
                  : 'Sign in to manage your study sessions.',
              style: hint.copyWith(color: mist),
            ),
          ],
          color: pine,
          padding: 21,
        ),
        space(24),
        if (verifying) ...[
          TextField(
            controller: code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Email verification code',
              prefixIcon: Icon(Icons.lock_outline),
            ),
          ),
        ] else ...[
          if (signup) ...[
            Wrap(
              spacing: 10,
              children: [
                for (final r in ['student', 'tutor'])
                  ChoiceChip(
                    label: Text(r == 'student' ? 'Student' : 'Peer tutor'),
                    selected: role == r,
                    selectedColor: mist,
                    onSelected: busy ? null : (_) => setState(() => role = r),
                  ),
              ],
            ),
            space(),
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            space(16),
            if (role == 'tutor' && picture != null) ...[
              const Text('Subjects you teach', style: h2),
              space(6),
              Wrap(
                spacing: 7,
                runSpacing: 3,
                children: [
                  for (final sub in items(picture!['subjects']))
                    FilterChip(
                      label: Text(sub['name']),
                      selected: selected.contains(sub['id']),
                      selectedColor: mist,
                      onSelected: busy
                          ? null
                          : (yes) => setState(() {
                              if (yes) {
                                selected.add(sub['id']);
                              } else {
                                selected.remove(sub['id']);
                              }
                            }),
                    ),
                ],
              ),
              space(18),
            ],
          ],
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enabled: !busy,
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
          ),
          space(16),
          TextField(
            controller: password,
            obscureText: hide,
            autocorrect: false,
            enableSuggestions: false,
            enabled: !busy,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              helperText: signup ? 'At least 8 characters' : null,
              suffixIcon: IconButton(
                tooltip: hide ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => hide = !hide),
                icon: Icon(
                  hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          space(18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: picture == null
                      ? Center(
                          child: busy
                              ? const CircularProgressIndicator()
                              : const Text('Picture unavailable'),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            base64Decode(picture!['image']),
                            fit: BoxFit.contain,
                            semanticLabel: 'CAPTCHA image',
                          ),
                        ),
                ),
              ),
              IconButton(
                onPressed: busy ? null : () => loadPicture(),
                tooltip: 'New picture',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          space(10),
          TextField(
            controller: answer,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Code from picture',
              prefixIcon: Icon(Icons.shield_outlined),
            ),
          ),
        ],
        if (error.isNotEmpty) problem(error),
        space(18),
        actionButton(
          busy
              ? 'Please wait…'
              : verifying
              ? 'Verify & create account'
              : signup
              ? 'Send email code'
              : 'Sign in',
          Icons.arrow_forward_rounded,
          busy || picture == null ? null : submit,
        ),
        space(6),
        TextButton(
          onPressed: busy ? null : () => reset(verifying || !signup),
          child: Text(
            verifying
                ? 'Edit details or request a new code'
                : signup
                ? 'Already registered? Sign in'
                : 'New here? Create an account',
          ),
        ),
      ]),
    );
  }
}
