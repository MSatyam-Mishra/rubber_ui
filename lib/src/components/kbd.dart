import 'package:flutter/widgets.dart';

import '../foundation/slime_body.dart';
import '../foundation/slime_surface.dart';
import '../foundation/slime_theme.dart';

/// A rubber keycap showing a keyboard key or shortcut.
class SlimeKbd extends StatelessWidget {
  const SlimeKbd(this.text, {super.key}) : child = null;

  /// A keycap with arbitrary content (e.g. an icon).
  const SlimeKbd.rich({super.key, required Widget this.child}) : text = null;

  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    return SlimeBody(
      color: theme.secondary,
      texture: SlimeTexture.none,
      borderRadius: 6,
      elevation: 0.7,
      squishiness: 0.9,
      padding: const EdgeInsets.fromLTRB(7, 2, 7, 3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 10),
        child: DefaultTextStyle.merge(
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.4, letterSpacing: 0.2),
          child: IconTheme.merge(data: const IconThemeData(size: 13), child: text != null ? Text(text!) : child!),
        ),
      ),
    );
  }
}

/// A row of [SlimeKbd]s for a key combination, e.g. `Ctrl` + `K`.
class SlimeKbdGroup extends StatelessWidget {
  const SlimeKbdGroup({super.key, required this.keys, this.separator = '+'});

  /// Builds a group from a list of key names.
  SlimeKbdGroup.keys(List<String> names, {super.key, this.separator = '+'})
      : keys = [for (final n in names) SlimeKbd(n)];

  final List<Widget> keys;

  /// Text between keys; null for none.
  final String? separator;

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final children = <Widget>[];
    for (var i = 0; i < keys.length; i++) {
      if (i > 0) {
        children.add(
          separator == null
              ? const SizedBox(width: 4)
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(separator!, style: theme.typography.small.copyWith(color: theme.mutedForeground)),
                ),
        );
      }
      children.add(keys[i]);
    }
    return Row(mainAxisSize: MainAxisSize.min, children: children);
  }
}
