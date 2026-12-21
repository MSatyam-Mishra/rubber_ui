import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo formDemo = Demo(
  name: 'Form',
  group: 'Forms',
  description:
      'Builds forms on the widgets-layer Form: validators, autovalidation, save and reset. '
      'When a submit fails every invalid field shakes like rubber, even if it already showed its error.',
  builder: _build,
);

Widget _build(BuildContext context) => const _FormDemo();

class _FormDemo extends StatefulWidget {
  const _FormDemo();

  @override
  State<_FormDemo> createState() => _FormDemoState();
}

class _Profile {
  String username = '';
  String email = '';
  String bio = '';
  bool terms = false;
}

final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class _FormDemoState extends State<_FormDemo> {
  final GlobalKey<RubberFormState> _profileForm = GlobalKey<RubberFormState>();
  final _Profile _profile = _Profile();
  int _submits = 0;
  String? _result;
  int? _invalidCount;

  final GlobalKey<RubberFormState> _signUpForm = GlobalKey<RubberFormState>();
  final TextEditingController _password = TextEditingController();
  bool _signedUp = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submitProfile() {
    final form = _profileForm.currentState!;
    final ok = form.submit();
    setState(() {
      _submits++;
      if (!ok) {
        _result = null;
        _invalidCount = form.form.fields.where((f) => f.hasError).length;
      }
    });
  }

  void _onProfileSaved() {
    final p = _profile;
    setState(() {
      _invalidCount = null;
      _result =
          'username: ${p.username}\nemail: ${p.email}\nbio: ${p.bio.isEmpty ? '(empty)' : p.bio}\nterms: ${p.terms}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;

    final profile = RubberForm(
      key: _profileForm,
      onSubmit: _onProfileSaved,
      child: RubberFieldGroup(
        spacing: 22,
        children: [
          RubberTextFormField(
            label: const Text('Username'),
            required: true,
            description: const Text('This is your public display name.'),
            placeholder: 'squishy_duck',
            leading: const RubberIcon(RubberIcons.user),
            validator: (v) {
              final text = (v ?? '').trim();
              if (text.isEmpty) return 'Pick a username.';
              if (text.length < 2) {
                return 'Username must be at least 2 characters.';
              }
              if (text.contains(' ')) return 'Spaces are not allowed.';
              return null;
            },
            onSaved: (v) => _profile.username = v?.trim() ?? '',
          ),
          RubberTextFormField(
            label: const Text('Email'),
            required: true,
            placeholder: 'you@example.com',
            leading: const RubberIcon(RubberIcons.mail),
            keyboardType: TextInputType.emailAddress,
            validator: (v) => _emailPattern.hasMatch((v ?? '').trim())
                ? null
                : 'Enter a valid email address.',
            onSaved: (v) => _profile.email = v?.trim() ?? '',
          ),
          RubberTextFormField(
            label: const Text('Bio'),
            description: const Text(
              'Tell us a little bit about yourself (160 characters max).',
            ),
            placeholder: 'I bounce back from everything.',
            maxLines: 5,
            minLines: 3,
            validator: (v) =>
                (v ?? '').length > 160 ? 'Keep it under 160 characters.' : null,
            onSaved: (v) => _profile.bio = v?.trim() ?? '',
          ),
          RubberFormField<bool>(
            initialValue: false,
            validator: (v) =>
                v == true ? null : 'You must accept the terms to continue.',
            onSaved: (v) => _profile.terms = v ?? false,
            builder: (field) => RubberCheckbox(
              value: field.value ?? false,
              invalid: field.hasError,
              onChanged: field.didChange,
              label: const Text('Accept terms and conditions'),
              description: const Text('You agree to keep things squishy.'),
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              RubberButton(
                onPressed: _submitProfile,
                child: const Text('Submit'),
              ),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: () {
                  _profileForm.currentState!.reset();
                  setState(() {
                    _result = null;
                    _invalidCount = null;
                  });
                },
                child: const Text('Reset'),
              ),
            ],
          ),
          if (_result != null)
            RubberAlert(
              key: ValueKey('ok$_submits'),
              variant: RubberAlertVariant.success,
              title: const Text('You submitted the following values'),
              description: Text(_result!, style: const TextStyle(height: 1.6)),
            ),
          if (_invalidCount != null)
            RubberAlert(
              key: ValueKey('bad$_submits'),
              variant: RubberAlertVariant.destructive,
              title: Text(
                _invalidCount == 1
                    ? '1 field needs attention'
                    : '$_invalidCount fields need attention',
              ),
              description: const Text(
                'Fix the highlighted fields and submit again.',
              ),
            ),
        ],
      ),
    );

    final signUp = RubberForm(
      key: _signUpForm,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onSubmit: () => setState(() => _signedUp = true),
      child: Builder(
        builder: (context) => RubberFieldGroup(
          children: [
            RubberTextFormField(
              controller: _password,
              label: const Text('Password'),
              obscureText: true,
              placeholder: 'At least 8 characters',
              leading: const RubberIcon(RubberIcons.lock),
              validator: (v) {
                final text = v ?? '';
                if (text.length < 8) return 'Use at least 8 characters.';
                if (!text.contains(RegExp(r'\d'))) {
                  return 'Add at least one number.';
                }
                return null;
              },
            ),
            RubberTextFormField(
              label: const Text('Confirm password'),
              obscureText: true,
              placeholder: 'Type it again',
              leading: const RubberIcon(RubberIcons.lock),
              validator: (v) =>
                  v == _password.text ? null : 'Passwords do not match.',
            ),
            Row(
              children: [
                RubberButton(
                  onPressed: () => RubberForm.of(context).submit(),
                  child: const Text('Create account'),
                ),
                const SizedBox(width: 14),
                if (_signedUp)
                  Flexible(
                    child: Text(
                      'Account created.',
                      style: type.small.copyWith(color: theme.mutedForeground),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Profile form',
          description: 'Submit it empty: every invalid field shakes. Submit again and they shake again.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: profile,
            ),
          ),
        ),
        DemoSection(
          title: 'Validate while typing',
          description: 'AutovalidateMode.onUserInteraction: a field checks itself once you have touched it.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: RubberBody(
                color: theme.surface,
                squishiness: 0.3,
                padding: const EdgeInsets.all(24),
                child: signUp,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
