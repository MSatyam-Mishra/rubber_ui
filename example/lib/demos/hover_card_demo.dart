import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo hoverCardDemo = Demo(
  name: 'Hover Card',
  group: 'Overlays',
  description:
      'For sighted users to preview content behind a link. After a short rest the rubber card grows out '
      'of the link, overshoots and wobbles into place, and it stays while the pointer travels onto it.',
  builder: _build,
);

Widget _build(BuildContext context) {
  final theme = RubberTheme.of(context);
  final type = theme.typography;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Profile preview',
        description: 'Hover the handle. The card opens after 600 ms and closes 300 ms after the pointer leaves it.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: RubberHoverCard(
            content: const _Profile(
              handle: '@flutterdev',
              name: 'Flutter',
              bio:
                  'The cross-platform UI toolkit for building beautiful apps from a single codebase, '
                  'created and maintained by Google.',
              joined: 'Joined December 2021',
            ),
            child: RubberButton(
              variant: RubberButtonVariant.link,
              onPressed: () {},
              child: const Text('@flutterdev'),
            ),
          ),
        ),
      ),
      DemoSection(
        title: 'Inline mentions',
        description: 'Hover cards work inside running text, too.',
        child: Text.rich(
          TextSpan(
            style: type.body.copyWith(fontSize: 15, height: 1.7),
            children: [
              const TextSpan(text: 'This kit was poured into its mold by '),
              _mention(
                context,
                const _Profile(
                  handle: '@dash',
                  name: 'Dash',
                  bio: 'Professional mascot. Flaps, flutters and occasionally ships widgets.',
                  joined: 'Joined May 2017',
                ),
              ),
              const TextSpan(text: ' with help from '),
              _mention(
                context,
                const _Profile(
                  handle: '@rubberduck',
                  name: 'Rubber Duck',
                  bio: 'Debugs by listening. Squeaks when squeezed. Wobbles when hovered.',
                  joined: 'Joined March 2023',
                ),
              ),
              const TextSpan(text: ' and the rest of the jelly crew.'),
            ],
          ),
        ),
      ),
      DemoSection(
        title: 'Placement and timing',
        description:
            'Pick a side, open instantly, or linger longer before closing.',
        child: DemoWrap(
          children: [
            RubberHoverCard(
              side: RubberSide.right,
              align: RubberAlign.start,
              width: 230,
              content: Text(
                'I open on the right side of my trigger.',
                style: type.body,
              ),
              child: _chip(context, 'Right side'),
            ),
            RubberHoverCard(
              side: RubberSide.top,
              openDelay: Duration.zero,
              width: 230,
              content: Text(
                'No waiting: I pop as soon as you arrive.',
                style: type.body,
              ),
              child: _chip(context, 'Instant'),
            ),
            RubberHoverCard(
              closeDelay: const Duration(milliseconds: 1200),
              width: 230,
              content: Text(
                'I hang around for over a second after you leave.',
                style: type.body,
              ),
              child: _chip(context, 'Slow to close'),
            ),
          ],
        ),
      ),
    ],
  );
}

InlineSpan _mention(BuildContext context, _Profile profile) {
  final theme = RubberTheme.of(context);
  final ink = theme.glow ? theme.primary.colors.first : theme.primary.deep;
  return WidgetSpan(
    alignment: PlaceholderAlignment.baseline,
    baseline: TextBaseline.alphabetic,
    child: RubberHoverCard(
      content: profile,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Text(
          profile.handle,
          style: theme.textStyle.copyWith(
            fontSize: 15,
            height: 1.7,
            color: ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

Widget _chip(BuildContext context, String label) {
  final theme = RubberTheme.of(context);
  return RubberBody(
    color: theme.secondary,
    texture: RubberTexture.none,
    borderRadius: 999,
    elevation: 0.7,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    child: Text(
      label,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
  );
}

class _Profile extends StatelessWidget {
  const _Profile({
    required this.handle,
    required this.name,
    required this.bio,
    required this.joined,
  });

  final String handle;
  final String name;
  final String bio;
  final String joined;

  @override
  Widget build(BuildContext context) {
    final theme = RubberTheme.of(context);
    final type = theme.typography;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RubberAvatar(name: name, size: 46),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                handle,
                style: type.large.copyWith(
                  fontSize: 15,
                  color: theme.surface.on,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                bio,
                style: type.body.copyWith(
                  fontSize: 13.5,
                  color: theme.surface.on,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  RubberIcon(
                    RubberIcons.calendar,
                    size: 14,
                    color: theme.mutedForeground,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      joined,
                      style: type.small.copyWith(
                        color: theme.mutedForeground,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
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
