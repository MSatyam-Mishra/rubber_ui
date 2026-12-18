import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../shell/docs_nav.dart';
import 'code_block.dart';

/// Marks [child] as the heading [id] of the current page, so the table of
/// contents can scroll to it.
class DocAnchor extends StatelessWidget {
  const DocAnchor({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final anchors = DocsNav.of(context).anchors;
    return KeyedSubtree(key: anchors.keyFor(id), child: child);
  }
}

/// The top of a page: eyebrow, title, badges, lead and prev / next arrows.
class DocHeader extends StatelessWidget {
  const DocHeader({super.key, required this.title, this.eyebrow, this.lead, this.badges = const [], this.holo = false});

  final String title;
  final String? eyebrow;
  final String? lead;
  final List<Widget> badges;

  /// Paint the title with the holographic gradient.
  final bool holo;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final nav = DocsNav.of(context);
    final index = docPages.indexWhere((p) => p.slug == nav.slug);
    final prev = index > 0 ? docPages[index - 1] : null;
    final next = index >= 0 && index < docPages.length - 1 ? docPages[index + 1] : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (eyebrow != null) ...[
                      Text(
                        eyebrow!.toUpperCase(),
                        style: theme.typography.small.copyWith(
                          color: theme.focusRing,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        RubberHeading(title, level: 1, holo: holo, divider: false),
                        ...badges,
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RubberTooltip(
                      message: prev == null ? 'First page' : 'Previous: ${prev.title}',
                      child: RubberButton.icon(
                        icon: const RubberIcon(RubberIcons.arrowLeft, size: 16),
                        variant: RubberButtonVariant.outline,
                        semanticLabel: 'Previous page',
                        onPressed: prev == null ? null : () => nav.go(prev.slug),
                      ),
                    ),
                    const SizedBox(width: 8),
                    RubberTooltip(
                      message: next == null ? 'Last page' : 'Next: ${next.title}',
                      child: RubberButton.icon(
                        icon: const RubberIcon(RubberIcons.arrowRight, size: 16),
                        variant: RubberButtonVariant.outline,
                        semanticLabel: 'Next page',
                        onPressed: next == null ? null : () => nav.go(next.slug),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (lead != null) ...[
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Text(lead!, style: theme.typography.lead.copyWith(height: 1.6)),
            ),
          ],
        ],
      ),
    );
  }
}

/// A linkable `h2` (or `h3`) heading with optional intro text.
class DocHeading extends StatelessWidget {
  const DocHeading({super.key, required this.id, required this.title, this.level = 2, this.intro});

  final String id;
  final String title;
  final int level;
  final String? intro;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return DocAnchor(
      id: id,
      child: Padding(
        padding: EdgeInsets.only(top: level == 2 ? 26 : 14, bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: level == 2 ? theme.typography.h2 : theme.typography.h3),
            if (intro != null) ...[
              const SizedBox(height: 8),
              Text(intro!, style: theme.typography.muted.copyWith(fontSize: 15, height: 1.6)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A rubber alert used as a note or tip inside prose.
class Callout extends StatelessWidget {
  const Callout({super.key, required this.title, required this.body, this.variant = RubberAlertVariant.info});

  final String title;
  final String body;
  final RubberAlertVariant variant;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18, top: 4),
      child: RubberAlert(
        variant: variant,
        entrance: RubberEntrance.none,
        icon: RubberIcon(switch (variant) {
          RubberAlertVariant.warning => RubberIcons.triangleAlert,
          RubberAlertVariant.destructive => RubberIcons.circleAlert,
          RubberAlertVariant.success => RubberIcons.circleCheck,
          _ => RubberIcons.info,
        }),
        title: Text(title),
        description: Text(body),
      ),
    );
  }
}

/// Spacing between blocks of a page.
class Gap extends StatelessWidget {
  const Gap([this.size = 18, Key? key]) : super(key: key);

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size);
}

/// Previous / next links at the bottom of every page.
class DocFooter extends StatelessWidget {
  const DocFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final nav = DocsNav.of(context);
    final index = docPages.indexWhere((p) => p.slug == nav.slug);
    final prev = index > 0 ? docPages[index - 1] : null;
    final next = index >= 0 && index < docPages.length - 1 ? docPages[index + 1] : null;
    Widget link(DocPage page, bool forward) => Expanded(
      child: RubberItem(
        variant: RubberItemVariant.outline,
        onPressed: () => nav.go(page.slug),
        leading: forward ? null : const RubberIcon(RubberIcons.arrowLeft),
        trailing: forward ? const RubberIcon(RubberIcons.arrowRight) : null,
        title: Text(
          page.title,
          textAlign: forward ? TextAlign.right : TextAlign.left,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        description: Text(
          forward ? 'Next' : 'Previous',
          textAlign: forward ? TextAlign.right : TextAlign.left,
          style: TextStyle(color: theme.mutedForeground),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 36),
      child: Column(
        children: [
          const RubberSeparator(),
          const SizedBox(height: 28),
          Row(
            children: [
              if (prev != null) link(prev, false) else const Spacer(),
              const SizedBox(width: 16),
              if (next != null) link(next, true) else const Spacer(),
            ],
          ),
        ],
      ),
    );
  }
}

/// A small outlined, monospaced pill (file paths, versions).
class MonoBadge extends StatelessWidget {
  const MonoBadge(this.text, {super.key, this.icon});

  final String text;
  final RubberIcons? icon;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return RubberBadge(
      variant: RubberBadgeVariant.outline,
      leading: icon == null ? null : RubberIcon(icon!, size: 13),
      child: Text(text, style: monoStyle(theme, size: 11.5, weight: FontWeight.w500).copyWith(height: 1.2)),
    );
  }
}
