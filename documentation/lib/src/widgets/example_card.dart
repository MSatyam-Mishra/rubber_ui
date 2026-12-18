import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import 'code_block.dart';
import 'doc_widgets.dart';

enum _View { preview, code }

/// A live example: a title, a Preview / Code switch and a framed preview.
///
/// The preview stays mounted while the code is shown, so the example keeps
/// its state when you flip back.
class ExampleCard extends StatefulWidget {
  const ExampleCard({
    super.key,
    required this.id,
    required this.title,
    this.description,
    required this.preview,
    this.code,
    this.previewPadding = const EdgeInsets.fromLTRB(28, 30, 28, 30),
  });

  /// Anchor id for the table of contents.
  final String id;
  final String title;
  final String? description;
  final Widget preview;
  final String? code;
  final EdgeInsetsGeometry previewPadding;

  @override
  State<ExampleCard> createState() => _ExampleCardState();
}

class _ExampleCardState extends State<ExampleCard> {
  _View _view = _View.preview;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final code = widget.code;
    final showCode = _view == _View.code && code != null;
    final frame = theme.foreground.withValues(alpha: theme.brightness == Brightness.dark ? 0.12 : 0.09);

    final header = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 10,
      spacing: 16,
      children: [
        Text(widget.title, style: theme.typography.h4),
        if (code != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RubberTooltip(
                message: 'Copy code',
                child: RubberButton.icon(
                  icon: const RubberIcon(RubberIcons.copy, size: 16),
                  variant: RubberButtonVariant.ghost,
                  semanticLabel: 'Copy code',
                  onPressed: () => copyToClipboard(context, code),
                ),
              ),
              const SizedBox(width: 6),
              RubberToggleGroup<_View>(
                size: RubberToggleSize.sm,
                variant: RubberToggleVariant.outline,
                value: {_view},
                onChanged: (v) {
                  if (v.isNotEmpty) setState(() => _view = v.first);
                },
                items: const [
                  RubberToggleGroupItem(
                    value: _View.preview,
                    icon: RubberIcon(RubberIcons.eye, size: 15),
                    label: Text('Preview'),
                  ),
                  RubberToggleGroupItem(
                    value: _View.code,
                    icon: RubberIcon(RubberIcons.terminal, size: 15),
                    label: Text('Code'),
                  ),
                ],
              ),
            ],
          ),
      ],
    );

    return DocAnchor(
      id: widget.id,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 44),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            if (widget.description != null) ...[
              const SizedBox(height: 6),
              Text(widget.description!, style: theme.typography.muted.copyWith(fontSize: 14, height: 1.55)),
            ],
            const SizedBox(height: 16),
            Visibility(
              visible: !showCode,
              maintainState: true,
              maintainAnimation: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(theme.radius + 4),
                  border: Border.all(color: frame),
                  color: theme.foreground.withValues(alpha: theme.brightness == Brightness.dark ? 0.015 : 0.012),
                ),
                child: Padding(padding: widget.previewPadding, child: widget.preview),
              ),
            ),
            if (showCode) CodeBlock(code, collapsedLines: 40, lineNumbers: true),
          ],
        ),
      ),
    );
  }
}
