import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo inputOtpDemo = Demo(
  name: 'Input OTP',
  group: 'Forms',
  description:
      'An accessible one-time-password field: a row of little rubber wells. Each character drops into '
      'its slot and the well jiggles as it lands; paste a whole code and it ripples in. Wrong codes make the '
      'slots shake their head.',
  builder: _build,
);

Widget _build(BuildContext context) => const _InputOtpDemo();

class _InputOtpDemo extends StatefulWidget {
  const _InputOtpDemo();

  @override
  State<_InputOtpDemo> createState() => _InputOtpDemoState();
}

enum _Verify { idle, checking, ok, wrong }

class _InputOtpDemoState extends State<_InputOtpDemo> {
  static const _secret = '424242';

  final TextEditingController _verifyCode = TextEditingController();
  String _six = '';
  String _pin = '';
  String _invite = '';
  _Verify _state = _Verify.idle;

  @override
  void dispose() {
    _verifyCode.dispose();
    super.dispose();
  }

  Future<void> _check(String code) async {
    if (code.length < 6) return;
    setState(() => _state = _Verify.checking);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _state = code == _secret ? _Verify.ok : _Verify.wrong);
  }

  void _reset() {
    _verifyCode.clear();
    setState(() => _state = _Verify.idle);
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final small = theme.typography.small.copyWith(fontWeight: FontWeight.w400);
    final Widget status = switch (_state) {
      _Verify.idle => Text(
        'Hint: the code is 424242.',
        style: small.copyWith(color: theme.mutedForeground),
      ),
      _Verify.checking => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RubberSpinner(size: 14),
          const SizedBox(width: 8),
          Text(
            'Checking...',
            style: small.copyWith(color: theme.mutedForeground),
          ),
        ],
      ),
      _Verify.ok => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RubberIcon(
            RubberIcons.circleCheck,
            size: 16,
            color: theme.glow ? theme.success.colors.first : theme.success.deep,
          ),
          const SizedBox(width: 6),
          Text(
            'Verified. Welcome back!',
            style: small.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.glow
                  ? theme.success.colors.first
                  : theme.success.deep,
            ),
          ),
        ],
      ),
      _Verify.wrong => Text(
        'That code is not right. Try again.',
        style: small.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.glow
              ? theme.destructive.colors.first
              : theme.destructive.deep,
        ),
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Six digits with a separator',
          description:
              'Type, paste or let your phone autofill. Backspace deletes.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberInputOtp(
                groups: const [3, 3],
                onChanged: (v) => setState(() => _six = v),
              ),
              const SizedBox(height: 10),
              DemoCaption(
                _six.isEmpty
                    ? 'Enter your one-time password.'
                    : 'You entered: $_six',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Four digits',
          description: 'A PIN, shown as rubber dots.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberInputOtp(
                length: 4,
                obscureText: true,
                gap: 10,
                semanticLabel: 'PIN',
                onChanged: (v) => setState(() => _pin = v),
              ),
              const SizedBox(height: 10),
              DemoCaption('${_pin.length} of 4 digits'),
            ],
          ),
        ),
        DemoSection(
          title: 'Letters and digits',
          description: 'An invite code in three pairs.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberInputOtp(
                alphanumeric: true,
                groups: const [2, 2, 2],
                slotSize: const Size(38, 46),
                semanticLabel: 'Invite code',
                onChanged: (v) => setState(() => _invite = v),
              ),
              const SizedBox(height: 10),
              DemoCaption(
                _invite.isEmpty
                    ? 'Try something like AB12CD.'
                    : 'Code: ${_invite.toUpperCase()}',
              ),
            ],
          ),
        ),
        DemoSection(
          title: 'Verify',
          description:
              'Completing the code checks it. A wrong one shakes the slots.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RubberInputOtp(
                controller: _verifyCode,
                groups: const [3, 3],
                invalid: _state == _Verify.wrong,
                enabled: _state != _Verify.ok,
                onChanged: (_) {
                  if (_state == _Verify.wrong) {
                    setState(() => _state = _Verify.idle);
                  }
                },
                onCompleted: _check,
              ),
              const SizedBox(height: 12),
              status,
              const SizedBox(height: 14),
              DemoWrap(
                spacing: 10,
                children: [
                  RubberButton(
                    loading: _state == _Verify.checking,
                    onPressed: _state == _Verify.ok
                        ? null
                        : () => _check(_verifyCode.text),
                    child: const Text('Verify'),
                  ),
                  RubberButton(
                    variant: RubberButtonVariant.ghost,
                    onPressed: _reset,
                    child: const Text('Start over'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
