import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../settings.dart';
import '../widgets/code_block.dart';

/// The top-right controls: color scheme, texture, customize and light / dark.
class ThemeControls extends StatelessWidget {
  const ThemeControls({super.key, this.compact = false, this.tiny = false});

  /// Icon-only triggers.
  final bool compact;

  /// Only the customize popover and the mode toggle.
  final bool tiny;

  @override
  Widget build(BuildContext context) {
    final scope = DocsSettingsScope.of(context);
    final s = scope.settings;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!tiny) ...[
          SchemeMenu(compact: compact),
          const SizedBox(width: 6),
          TextureMenu(compact: compact),
          const SizedBox(width: 6),
        ],
        const CustomizePopover(),
        const SizedBox(width: 6),
        RubberTooltip(
          message: s.dark ? 'Switch to light mode' : 'Switch to dark mode',
          child: RubberButton.icon(
            icon: RubberIcon(s.dark ? RubberIcons.sun : RubberIcons.moon, size: 17),
            variant: RubberButtonVariant.secondary,
            semanticLabel: s.dark ? 'Light mode' : 'Dark mode',
            onPressed: () => scope.update((s) => s.copyWith(dark: !s.dark)),
          ),
        ),
      ],
    );
  }
}

/// A flat dot showing a scheme's primary gradient.
class SchemeDot extends StatelessWidget {
  const SchemeDot({super.key, required this.scheme, this.gradient = true, this.size = 14, this.ring = false});

  final RubberScheme scheme;
  final bool gradient;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final c = gradient ? scheme.primary : scheme.primary.toSolid();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.isSolid ? c.colors.first : null,
        gradient: c.isSolid
            ? null
            : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: c.colors),
        border: Border.all(color: ring ? theme.foreground : c.rim.withValues(alpha: 0.9), width: ring ? 2 : 1.2),
        boxShadow: [BoxShadow(color: c.deep.withValues(alpha: 0.35), blurRadius: 3, offset: const Offset(0, 1))],
      ),
    );
  }
}

/// A tiny live piece of rubber wearing [texture].
class TextureSwatch extends StatelessWidget {
  const TextureSwatch({super.key, required this.texture, this.size = 18});

  final RubberTexture texture;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    return SizedBox.square(
      dimension: size,
      child: RubberBody(
        borderRadius: size * 0.32,
        color: theme.primary,
        texture: texture,
        interactive: false,
        elevation: 0.4,
      ),
    );
  }
}

/// The color schemes, by family: one row each in [SchemeGrid].
const List<List<RubberScheme>> schemeFamilies = [
  [
    RubberScheme.ember,
    RubberScheme.honey,
    RubberScheme.citrus,
    RubberScheme.scarlet,
    RubberScheme.raspberry,
    RubberScheme.sorbet,
    RubberScheme.blush,
  ],
  [
    RubberScheme.magenta,
    RubberScheme.berry,
    RubberScheme.wine,
    RubberScheme.orchid,
    RubberScheme.plum,
    RubberScheme.dusk,
    RubberScheme.amethyst,
  ],
  [
    RubberScheme.royal,
    RubberScheme.cobalt,
    RubberScheme.twilight,
    RubberScheme.deepSea,
    RubberScheme.harbor,
    RubberScheme.steel,
  ],
  [
    RubberScheme.teal,
    RubberScheme.emerald,
    RubberScheme.lagoon,
    RubberScheme.fern,
    RubberScheme.moss,
    RubberScheme.olive,
  ],
  [RubberScheme.clay, RubberScheme.slate, RubberScheme.graphite, RubberScheme.onyx],
];

/// The color scheme picker in the top bar: a popover with every gradient
/// and the gradient / solid switch.
class SchemeMenu extends StatelessWidget {
  const SchemeMenu({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = DocsSettingsScope.of(context).settings;
    return RubberPopover(
      align: RubberAlign.end,
      width: 318,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      builder: (context, controller) => RubberTooltip(
        message: 'Color scheme',
        enabled: compact,
        child: RubberButton(
          variant: RubberButtonVariant.ghost,
          size: compact ? RubberButtonSize.icon : RubberButtonSize.sm,
          leading: compact ? null : SchemeDot(scheme: s.scheme, gradient: s.gradient),
          trailing: compact ? null : const RubberIcon(RubberIcons.chevronDown, size: 14),
          semanticLabel: 'Color scheme: ${s.scheme.label}',
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          child: compact ? SchemeDot(scheme: s.scheme, gradient: s.gradient, size: 16) : Text(s.scheme.label),
        ),
      ),
      content: const _SchemePicker(),
    );
  }
}

class _SchemePicker extends StatelessWidget {
  const _SchemePicker();

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final scope = DocsSettingsScope.of(context);
    final s = scope.settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Color scheme', style: theme.typography.large)),
            Text(s.scheme.label, style: theme.typography.small.copyWith(color: theme.mutedForeground)),
          ],
        ),
        const SizedBox(height: 12),
        const SchemeGrid(),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: Text('Gradient fill', style: theme.textStyle)),
            RubberSwitch(
              value: s.gradient,
              semanticLabel: 'Gradient fill',
              onChanged: (v) => scope.update((s) => s.copyWith(gradient: v)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Every scheme as a little piece of rubber, a row per family; tap one to
/// use it.
class SchemeGrid extends StatelessWidget {
  const SchemeGrid({super.key, this.size = 34, this.spacing = 7});

  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final scope = DocsSettingsScope.of(context);
    final s = scope.settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: spacing,
      children: [
        for (final family in schemeFamilies)
          Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final scheme in family)
                _SchemeSwatch(
                  scheme: scheme,
                  gradient: s.gradient,
                  size: size,
                  selected: s.scheme == scheme,
                  onTap: () => scope.update((s) => s.copyWith(scheme: scheme)),
                ),
            ],
          ),
      ],
    );
  }
}

class _SchemeSwatch extends StatelessWidget {
  const _SchemeSwatch({
    required this.scheme,
    required this.gradient,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  final RubberScheme scheme;
  final bool gradient;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final c = gradient ? scheme.primary : scheme.primary.toSolid();
    return RubberTooltip(
      message: scheme.label,
      child: Semantics(
        button: true,
        selected: selected,
        label: scheme.label,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: RubberBody(
                color: c,
                borderRadius: size * 0.3,
                alive: false,
                elevation: 0.5,
                squishiness: 0.8,
                ringColor: theme.foreground,
                ringWidth: selected ? 2 : 0,
                child: selected
                    ? Center(
                        child: RubberIcon(RubberIcons.check, size: size * 0.45, color: c.on),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dropdown of the textures inside the rubber.
class TextureMenu extends StatelessWidget {
  const TextureMenu({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scope = DocsSettingsScope.of(context);
    final s = scope.settings;
    return RubberDropdownMenu(
      align: RubberAlign.end,
      minWidth: 210,
      semanticLabel: 'Texture',
      builder: (context, controller) => RubberTooltip(
        message: 'Texture',
        enabled: compact,
        child: RubberButton(
          variant: RubberButtonVariant.ghost,
          size: compact ? RubberButtonSize.icon : RubberButtonSize.sm,
          leading: compact ? null : TextureSwatch(texture: s.textureChoice.texture, size: 16),
          trailing: compact ? null : const RubberIcon(RubberIcons.chevronDown, size: 14),
          semanticLabel: 'Texture: ${s.textureChoice.name}',
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          child: compact ? TextureSwatch(texture: s.textureChoice.texture, size: 17) : Text(s.textureChoice.name),
        ),
      ),
      children: [
        const RubberMenuLabel(child: Text('Texture')),
        RubberMenuRadioGroup<int>(
          value: s.texture,
          onChanged: (v) => scope.update((s) => s.copyWith(texture: v)),
          children: [
            for (var i = 0; i < textureChoices.length; i++)
              RubberMenuRadioItem<int>(
                value: i,
                textValue: textureChoices[i].name,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextureSwatch(texture: textureChoices[i].texture),
                    const SizedBox(width: 10),
                    Text(textureChoices[i].name),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Everything else: mode, scheme, fill, texture, finish, wobble, idle
/// motion and corner radius, plus "copy theme code" and reset.
class CustomizePopover extends StatelessWidget {
  const CustomizePopover({super.key});

  @override
  Widget build(BuildContext context) {
    return RubberPopover(
      align: RubberAlign.end,
      width: 340,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      builder: (context, controller) => RubberTooltip(
        message: 'Customize theme',
        child: RubberButton.icon(
          icon: const RubberIcon(RubberIcons.settings, size: 17),
          variant: RubberButtonVariant.ghost,
          semanticLabel: 'Customize theme',
          onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
      content: const ThemeCustomizer(),
    );
  }
}

/// The body of the customize popover; also used inline on the Theming page.
class ThemeCustomizer extends StatelessWidget {
  const ThemeCustomizer({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final scope = DocsSettingsScope.of(context);
    final s = scope.settings;
    void set(DocsSettings Function(DocsSettings s) f) => scope.update(f);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text(text, style: theme.typography.small.copyWith(color: theme.mutedForeground)),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Customize', style: theme.typography.h4)),
            RubberTooltip(
              message: 'Reset to defaults',
              child: RubberButton.icon(
                icon: const RubberIcon(RubberIcons.refresh, size: 16),
                variant: RubberButtonVariant.ghost,
                semanticLabel: 'Reset theme',
                onPressed: () => set((s) => DocsSettings(dark: s.dark)),
              ),
            ),
          ],
        ),
        Text('Every page re-pours itself in your rubber.', style: theme.typography.muted.copyWith(fontSize: 13)),
        label('Mode'),
        RubberToggleGroup<bool>(
          size: RubberToggleSize.sm,
          variant: RubberToggleVariant.outline,
          value: {s.dark},
          onChanged: (v) {
            if (v.isNotEmpty) set((s) => s.copyWith(dark: v.first));
          },
          items: const [
            RubberToggleGroupItem(value: false, icon: RubberIcon(RubberIcons.sun, size: 15), label: Text('Light')),
            RubberToggleGroupItem(value: true, icon: RubberIcon(RubberIcons.moon, size: 15), label: Text('Dark')),
          ],
        ),
        label('Color \u00b7 ${s.scheme.label}'),
        const SchemeGrid(size: 32, spacing: 6),
        label('Fill'),
        RubberToggleGroup<bool>(
          size: RubberToggleSize.sm,
          variant: RubberToggleVariant.outline,
          value: {s.gradient},
          onChanged: (v) {
            if (v.isNotEmpty) set((s) => s.copyWith(gradient: v.first));
          },
          items: const [
            RubberToggleGroupItem(value: true, label: Text('Gradient')),
            RubberToggleGroupItem(value: false, label: Text('Solid')),
          ],
        ),
        label('Texture'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < textureChoices.length; i++)
              RubberToggle(
                size: RubberToggleSize.sm,
                variant: RubberToggleVariant.outline,
                pressed: s.texture == i,
                onPressedChanged: (_) => set((s) => s.copyWith(texture: i)),
                label: Text(textureChoices[i].name),
              ),
          ],
        ),
        label('Finish'),
        RubberToggleGroup<RubberFinish>(
          size: RubberToggleSize.sm,
          variant: RubberToggleVariant.outline,
          value: {s.finish},
          onChanged: (v) {
            if (v.isNotEmpty) set((s) => s.copyWith(finish: v.first));
          },
          items: [for (final f in RubberFinish.values) RubberToggleGroupItem(value: f, label: Text(finishLabel(f)))],
        ),
        label('Wobble'),
        RubberToggleGroup<int>(
          size: RubberToggleSize.sm,
          variant: RubberToggleVariant.outline,
          value: {s.wobble},
          onChanged: (v) {
            if (v.isNotEmpty) set((s) => s.copyWith(wobble: v.first));
          },
          items: [
            for (var i = 0; i < wobbleChoices.length; i++)
              RubberToggleGroupItem(value: i, label: Text(wobbleChoices[i].name)),
          ],
        ),
        const SizedBox(height: 14),
        RubberSwitch(
          value: s.alive,
          onChanged: (v) => set((s) => s.copyWith(alive: v)),
          label: const Text('Idle wobble'),
          description: const Text('Surfaces breathe gently when left alone.'),
          expand: true,
        ),
        label('Corner radius · ${s.radius.round()}'),
        RubberSlider(
          value: s.radius,
          min: 4,
          max: 28,
          step: 1,
          onChanged: (v) => set((s) => s.copyWith(radius: v)),
          semanticLabel: 'Corner radius',
        ),
        const SizedBox(height: 16),
        RubberButton(
          variant: RubberButtonVariant.secondary,
          size: RubberButtonSize.sm,
          expand: true,
          leading: const RubberIcon(RubberIcons.copy, size: 15),
          onPressed: () => copyToClipboard(context, s.themeCode, message: 'Theme code copied'),
          child: const Text('Copy theme code'),
        ),
      ],
    );
  }
}
