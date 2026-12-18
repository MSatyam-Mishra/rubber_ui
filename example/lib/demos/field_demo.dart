import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo fieldDemo = Demo(
  name: 'Field',
  group: 'Forms',
  description:
      'Combines a label, a control, helper text and a validation message into one accessible field. '
      'When a field turns invalid it shakes like a jolted block of rubber and the message drops in with a bounce.',
  builder: _build,
);

Widget _build(BuildContext context) => const _FieldDemo();

class _FieldDemo extends StatefulWidget {
  const _FieldDemo();

  @override
  State<_FieldDemo> createState() => _FieldDemoState();
}

class _FieldDemoState extends State<_FieldDemo> {
  final _name = TextEditingController();
  final _card = TextEditingController();
  final _month = TextEditingController();
  final _year = TextEditingController();
  final _cvv = TextEditingController();
  final _comments = TextEditingController();
  final _username = TextEditingController();
  final _nameFocus = FocusNode();
  final _cardFocus = FocusNode();

  bool _sameAsShipping = true;
  String? _nameError, _cardError, _expiryError, _cvvError;
  String? _usernameError;
  int _attempts = 0;
  bool _paid = false;

  final Map<String, bool> _desktop = {
    'Hard disks': true,
    'External disks': true,
    'CDs, DVDs, and iPods': false,
    'Connected servers': false,
  };
  bool _sync = true;
  bool _beta = false;

  @override
  void initState() {
    super.initState();
    _username.addListener(_checkUsername);
  }

  @override
  void dispose() {
    for (final c in [_name, _card, _month, _year, _cvv, _comments, _username]) {
      c.dispose();
    }
    _nameFocus.dispose();
    _cardFocus.dispose();
    super.dispose();
  }

  void _checkUsername() {
    final text = _username.text;
    String? error;
    if (text.isNotEmpty && text.length < 3) {
      error = 'Use at least 3 characters.';
    } else if (text.contains(' ')) {
      error = 'Spaces are not allowed.';
    } else if (text.toLowerCase() == 'admin') {
      error = 'That username is taken.';
    }
    if (error != _usernameError) setState(() => _usernameError = error);
  }

  void _pay() {
    final digits = _card.text.replaceAll(' ', '');
    final month = int.tryParse(_month.text);
    final year = int.tryParse(_year.text);
    setState(() {
      _attempts++;
      _nameError = _name.text.trim().isEmpty
          ? 'Enter the name printed on your card.'
          : null;
      _cardError = digits.length != 16 ? 'Card numbers have 16 digits.' : null;
      _expiryError = month == null || month < 1 || month > 12 || year == null
          ? 'Use a valid MM / YY.'
          : null;
      _cvvError = RegExp(r'^\d{3,4}$').hasMatch(_cvv.text)
          ? null
          : '3 or 4 digits.';
      _paid =
          _nameError == null &&
          _cardError == null &&
          _expiryError == null &&
          _cvvError == null;
    });
  }

  void _cancel() {
    for (final c in [_name, _card, _month, _year, _cvv, _comments]) {
      c.clear();
    }
    setState(() {
      _nameError = _cardError = _expiryError = _cvvError = null;
      _paid = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final digits = [FilteringTextInputFormatter.digitsOnly];

    final payment = RubberBody(
      color: theme.surface,
      squishiness: 0.3,
      padding: const EdgeInsets.all(24),
      child: RubberFieldGroup(
        spacing: 26,
        children: [
          RubberFieldSet(
            legend: const Text('Payment method'),
            description: const Text(
              'All transactions are secure and encrypted.',
            ),
            children: [
              RubberField(
                label: const Text('Name on card'),
                required: true,
                error: _nameError,
                shakeToken: _attempts,
                focusNode: _nameFocus,
                child: RubberInput(
                  controller: _name,
                  focusNode: _nameFocus,
                  placeholder: 'Mira Okafor',
                ),
              ),
              RubberField(
                label: const Text('Card number'),
                required: true,
                description: const Text('Enter your 16-digit card number.'),
                error: _cardError,
                shakeToken: _attempts,
                focusNode: _cardFocus,
                child: RubberInput(
                  controller: _card,
                  focusNode: _cardFocus,
                  placeholder: '1234 5678 9012 3456',
                  leading: const RubberIcon(RubberIcons.creditCard),
                  keyboardType: TextInputType.number,
                  maxLength: 19,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d ]')),
                  ],
                  invalid: _cardError != null,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: RubberField(
                      label: const Text('Month'),
                      error: _expiryError,
                      shakeToken: _attempts,
                      child: RubberInput(
                        controller: _month,
                        placeholder: 'MM',
                        maxLength: 2,
                        inputFormatters: digits,
                        invalid: _expiryError != null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: RubberField(
                      label: const Text('Year'),
                      child: RubberInput(
                        controller: _year,
                        placeholder: 'YY',
                        maxLength: 2,
                        inputFormatters: digits,
                        invalid: _expiryError != null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: RubberField(
                      label: const Text('CVV'),
                      error: _cvvError,
                      shakeToken: _attempts,
                      child: RubberInput(
                        controller: _cvv,
                        placeholder: '123',
                        maxLength: 4,
                        obscureText: true,
                        inputFormatters: digits,
                        invalid: _cvvError != null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const RubberSeparator(),
          RubberFieldSet(
            legend: const Text('Billing address'),
            description: const Text(
              'The billing address associated with your payment method.',
            ),
            children: [
              RubberField(
                orientation: RubberFieldOrientation.horizontal,
                label: const Text('Same as shipping address'),
                onLabelTap: () =>
                    setState(() => _sameAsShipping = !_sameAsShipping),
                child: RubberCheckbox(
                  value: _sameAsShipping,
                  onChanged: (v) =>
                      setState(() => _sameAsShipping = v ?? false),
                ),
              ),
            ],
          ),
          RubberField(
            label: const Text('Comments'),
            child: RubberInput(
              controller: _comments,
              placeholder: 'Add any additional comments',
              maxLines: 4,
              minLines: 3,
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              RubberButton(onPressed: _pay, child: const Text('Submit')),
              RubberButton(
                variant: RubberButtonVariant.outline,
                onPressed: _cancel,
                child: const Text('Cancel'),
              ),
            ],
          ),
          if (_paid)
            const RubberAlert(
              variant: RubberAlertVariant.success,
              title: Text('Payment details saved'),
              description: Text('Nothing was charged: this is a demo.'),
            ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DemoSection(
          title: 'Payment method',
          description: 'Field sets group related fields. Press Submit with empty fields to see them shake.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: payment,
            ),
          ),
        ),
        DemoSection(
          title: 'Checkbox fields',
          description: 'Horizontal fields put the label beside the control; tapping the label toggles it.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: RubberFieldSet(
                legend: const Text('Show these items on the desktop'),
                description: const Text(
                  'Select the items you want to show on the desktop.',
                ),
                spacing: 14,
                children: [
                  for (final entry in _desktop.entries)
                    RubberField(
                      orientation: RubberFieldOrientation.horizontal,
                      label: Text(entry.key),
                      onLabelTap: () =>
                          setState(() => _desktop[entry.key] = !entry.value),
                      child: RubberCheckbox(
                        value: entry.value,
                        onChanged: (v) =>
                            setState(() => _desktop[entry.key] = v ?? false),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Trailing controls and side labels',
          description: 'Settings rows keep the control at the end; a fixed label width lines text fields up.',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: RubberFieldGroup(
                children: [
                  RubberField(
                    orientation: RubberFieldOrientation.horizontal,
                    trailingControl: true,
                    label: const Text('Sync settings'),
                    description: const Text(
                      'Keep your theme and shortcuts the same on every device.',
                    ),
                    onLabelTap: () => setState(() => _sync = !_sync),
                    child: RubberCheckbox(
                      value: _sync,
                      onChanged: (v) => setState(() => _sync = v ?? false),
                    ),
                  ),
                  RubberField(
                    orientation: RubberFieldOrientation.horizontal,
                    trailingControl: true,
                    label: const Text('Beta features'),
                    description: const Text(
                      'Try new rubber before it has fully set.',
                    ),
                    onLabelTap: () => setState(() => _beta = !_beta),
                    child: RubberCheckbox(
                      value: _beta,
                      onChanged: (v) => setState(() => _beta = v ?? false),
                    ),
                  ),
                  const RubberField(
                    orientation: RubberFieldOrientation.horizontal,
                    trailingControl: true,
                    labelWidth: 110,
                    label: Text('Display name'),
                    child: RubberInput(placeholder: 'Jelly Bean'),
                  ),
                ],
              ),
            ),
          ),
        ),
        DemoSection(
          title: 'Validation and disabled',
          description: 'The message updates as you type; every new error shakes the field again. Try "admin".',
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: RubberFieldGroup(
                children: [
                  RubberField(
                    label: const Text('Username'),
                    description: const Text('Letters and numbers, no spaces.'),
                    error: _usernameError,
                    child: RubberInput(
                      controller: _username,
                      placeholder: 'squishy_duck',
                      leading: const RubberIcon(RubberIcons.user),
                      invalid: _usernameError != null,
                    ),
                  ),
                  const RubberField(
                    label: Text('Workspace URL'),
                    description: Text('Ask an owner to change it.'),
                    disabled: true,
                    child: RubberInput(
                      placeholder: 'rubber.ui/jelly',
                      enabled: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
