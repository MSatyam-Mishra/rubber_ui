import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/slime_color.dart';
import 'field.dart';
import 'input.dart';

/// A [Form] whose fields shake when a submit fails.
///
/// Put [SlimeFormField]s and [SlimeTextFormField]s inside (plain
/// [FormField]s work too) and call [SlimeFormState.submit] from a button:
///
/// ```dart
/// SlimeForm(
///   onSubmit: () => save(),
///   child: Builder(
///     builder: (context) => Column(children: [
///       SlimeTextFormField(label: const Text('Username'), validator: ...),
///       SlimeButton(
///         onPressed: () => SlimeForm.of(context).submit(),
///         child: const Text('Submit'),
///       ),
///     ]),
///   ),
/// )
/// ```
///
/// Or keep a `GlobalKey<SlimeFormState>` and call `validate()` / `submit()`
/// on it. Every field that is invalid after a failed validation jiggles
/// like jolted rubber, even if it already showed the same error.
class SlimeForm extends StatefulWidget {
  const SlimeForm({
    super.key,
    required this.child,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.onChanged,
    this.onSubmit,
  });

  final Widget child;

  /// When the fields validate themselves (see [Form.autovalidateMode]).
  final AutovalidateMode autovalidateMode;

  /// Called whenever any field changes.
  final VoidCallback? onChanged;

  /// Called by [SlimeFormState.submit] after every field validated and saved.
  final VoidCallback? onSubmit;

  /// The closest [SlimeFormState] above [context], or null.
  static SlimeFormState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SlimeFormScope>()?.state;

  /// The closest [SlimeFormState] above [context].
  static SlimeFormState of(BuildContext context) {
    final state = maybeOf(context);
    assert(state != null, 'SlimeForm.of() called with a context that does not contain a SlimeForm.');
    return state!;
  }

  @override
  State<SlimeForm> createState() => SlimeFormState();
}

/// State of a [SlimeForm]: validate, save, reset and submit its fields.
class SlimeFormState extends State<SlimeForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  int _shakes = 0;

  /// The underlying widgets-layer [FormState].
  FormState get form => _formKey.currentState!;

  /// Validates every field; invalid ones show their error and shake.
  /// Returns true when all fields are valid.
  bool validate() {
    final ok = form.validate();
    if (!ok) shakeInvalid();
    return ok;
  }

  /// Saves every field (calls their `onSaved`).
  void save() => form.save();

  /// Resets every field to its initial value and clears the errors.
  void reset() => form.reset();

  /// Validates; when valid, saves and calls [SlimeForm.onSubmit]. Returns
  /// whether the form was valid.
  bool submit() {
    if (!validate()) return false;
    save();
    widget.onSubmit?.call();
    return true;
  }

  /// Makes every field that currently shows an error shake.
  void shakeInvalid() => setState(() => _shakes++);

  @override
  Widget build(BuildContext context) {
    return _SlimeFormScope(
      state: this,
      shakes: _shakes,
      child: Form(
        key: _formKey,
        autovalidateMode: widget.autovalidateMode,
        onChanged: widget.onChanged,
        child: widget.child,
      ),
    );
  }
}

class _SlimeFormScope extends InheritedWidget {
  const _SlimeFormScope({required this.state, required this.shakes, required super.child});

  final SlimeFormState state;
  final int shakes;

  static int shakesOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SlimeFormScope>()?.shakes ?? 0;

  @override
  bool updateShouldNotify(_SlimeFormScope oldWidget) => oldWidget.shakes != shakes || oldWidget.state != state;
}

/// A [FormField] rendered as a [SlimeField]: [builder] returns the control
/// and the field adds the label, description and the validation message
/// (which drops in while the field shakes).
///
/// ```dart
/// SlimeFormField<bool>(
///   initialValue: false,
///   validator: (v) => v == true ? null : 'You must accept the terms.',
///   builder: (field) => SlimeCheckbox(
///     value: field.value ?? false,
///     invalid: field.hasError,
///     label: const Text('Accept terms and conditions'),
///     onChanged: field.didChange,
///   ),
/// )
/// ```
class SlimeFormField<T> extends FormField<T> {
  SlimeFormField({
    super.key,
    required FormFieldBuilder<T> builder,
    Widget? label,
    Widget? description,
    SlimeFieldOrientation orientation = SlimeFieldOrientation.vertical,
    bool trailingControl = false,
    bool required = false,
    void Function(FormFieldState<T> field)? onLabelTap,
    super.onSaved,
    super.validator,
    super.initialValue,
    super.enabled,
    super.autovalidateMode,
    super.forceErrorText,
    super.restorationId,
    super.onReset,
  }) : super(
          builder: (field) => SlimeField(
            label: label,
            description: description,
            error: field.errorText,
            orientation: orientation,
            trailingControl: trailingControl,
            required: required,
            disabled: !field.widget.enabled,
            onLabelTap: onLabelTap == null || !field.widget.enabled ? null : () => onLabelTap(field),
            shakeToken: _SlimeFormScope.shakesOf(field.context),
            child: builder(field),
          ),
        );
}

/// A [SlimeInput] that takes part in a [Form]: validator, autovalidate
/// mode, `onSaved`, reset. Shows its label, description and error like a
/// [SlimeField] and shakes when it becomes invalid.
class SlimeTextFormField extends FormField<String> {
  SlimeTextFormField({
    super.key,
    this.controller,
    String? initialValue,
    Widget? label,
    Widget? description,
    bool required = false,
    this.focusNode,
    String? placeholder,
    Widget? leading,
    Widget? trailing,
    bool obscureText = false,
    bool readOnly = false,
    bool autofocus = false,
    int? maxLines = 1,
    int? minLines,
    int? maxLength,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    Iterable<String>? autofillHints,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    VoidCallback? onEditingComplete,
    SlimeColor? color,
    String? semanticLabel,
    super.onSaved,
    super.validator,
    super.enabled,
    super.autovalidateMode,
    super.forceErrorText,
    super.restorationId,
    super.onReset,
  })  : assert(controller == null || initialValue == null, 'Give either a controller or an initialValue.'),
        super(
          initialValue: controller?.text ?? initialValue ?? '',
          builder: (field) {
            final state = field as _SlimeTextFormFieldState;
            return SlimeField(
              label: label,
              description: description,
              error: field.errorText,
              required: required,
              disabled: !field.widget.enabled,
              focusNode: state._focus,
              shakeToken: _SlimeFormScope.shakesOf(field.context),
              child: SlimeInput(
                controller: state._controller,
                focusNode: state._focus,
                placeholder: placeholder,
                leading: leading,
                trailing: trailing,
                obscureText: obscureText,
                readOnly: readOnly,
                autofocus: autofocus,
                enabled: field.widget.enabled,
                maxLines: maxLines,
                minLines: minLines,
                maxLength: maxLength,
                keyboardType: keyboardType,
                textInputAction: textInputAction,
                textCapitalization: textCapitalization,
                inputFormatters: inputFormatters,
                autofillHints: autofillHints,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                onEditingComplete: onEditingComplete,
                invalid: field.hasError,
                color: color,
                semanticLabel: semanticLabel,
              ),
            );
          },
        );

  /// Controls the text. One is created (from `initialValue`) when omitted.
  final TextEditingController? controller;

  /// Focus of the input; tapping the label focuses it. One is created when
  /// omitted.
  final FocusNode? focusNode;

  @override
  FormFieldState<String> createState() => _SlimeTextFormFieldState();
}

class _SlimeTextFormFieldState extends FormFieldState<String> {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;

  SlimeTextFormField get _field => widget as SlimeTextFormField;

  TextEditingController get _controller => _field.controller ?? _ownController!;
  FocusNode get _focus => _field.focusNode ?? (_ownFocus ??= FocusNode(debugLabel: 'SlimeTextFormField'));

  @override
  void initState() {
    super.initState();
    if (_field.controller == null) _ownController = TextEditingController(text: widget.initialValue);
    _controller.addListener(_controllerChanged);
  }

  @override
  void didUpdateWidget(SlimeTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_field.controller != oldWidget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_controllerChanged);
      if (_field.controller == null) {
        _ownController = TextEditingController.fromValue(oldWidget.controller?.value);
      } else {
        _ownController?.dispose();
        _ownController = null;
        setValue(_field.controller!.text);
      }
      _controller.addListener(_controllerChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_controllerChanged);
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  void didChange(String? value) {
    super.didChange(value);
    if (_controller.text != (value ?? '')) _controller.text = value ?? '';
  }

  @override
  void reset() {
    // Update the text first: the listener reports it, then the reset clears
    // the interaction flag and the error.
    final initial = widget.initialValue ?? '';
    if (_controller.text != initial) _controller.text = initial;
    super.reset();
  }

  void _controllerChanged() {
    if (_controller.text != value) didChange(_controller.text);
  }
}
