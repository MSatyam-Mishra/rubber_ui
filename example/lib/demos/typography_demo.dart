import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo typographyDemo = Demo(
  name: 'Typography',
  group: 'Display',
  description: 'Styles for headings, paragraphs, quotes, lists and inline code. Holographic headings shimmer with '
      'the primary gradient; quote bars, code wells and list beads are little pieces of rubber.',
  builder: _build,
);

Widget _build(BuildContext context) {
  return const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(title: 'Article', child: _Article()),
      DemoSection(title: 'Headings', child: _Headings()),
      DemoSection(title: 'Text styles', child: _TextStyles()),
    ],
  );
}

class _Article extends StatelessWidget {
  const _Article();

  @override
  Widget build(BuildContext context) {
    final theme = SlimeTheme.of(context);
    final bold = TextStyle(fontWeight: FontWeight.w700, color: theme.foreground);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SlimeHeading('The Great Rubber Shortage', holo: true),
          const SizedBox(height: 14),
          const SlimeLead(
            'Once upon a time, in a kingdom made almost entirely of bouncy things, the royal rubber mine ran dry. '
            'Balls stopped bouncing. Buttons stopped squishing. The people were not amused.',
          ),
          const SizedBox(height: 36),
          const SlimeHeading("The Queen's Plan", level: 2),
          const SizedBox(height: 16),
          SlimeParagraph.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Queen Elastica, a practical ruler, gathered her advisors and proposed a solution: every '
                      'citizen would donate one ',
                ),
                TextSpan(text: 'squeaky toy', style: bold),
                const TextSpan(text: ' a week to the royal melting pot. She even wrote the decree herself, in a file called '),
                SlimeInlineCode.span('decree.dart'),
                const TextSpan(text: ', and pinned it to the palace door.'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SlimeBlockquote(
            '"If we cannot mine rubber," she said, "then we shall recycle our way back to bounciness."',
            cite: 'Queen Elastica',
          ),
          const SizedBox(height: 30),
          const SlimeHeading('The Squeak Tax', level: 3),
          const SizedBox(height: 12),
          const SlimeParagraph('The donation was collected in tiers, depending on how loudly a toy squeaked:'),
          const SizedBox(height: 12),
          const SlimeList(
            items: [
              Text('Gentle squeak: one rubber duck'),
              Text('Respectable squeak: two bouncy balls'),
              Text('Deafening squeak: a whole wobbly jelly mould'),
            ],
          ),
          const SizedBox(height: 16),
          const SlimeParagraph(
            'Within a month the toy boxes of the kingdom were empty, and the melting pot was full. Nobody had '
            'thought about what to do next.',
          ),
          const SizedBox(height: 30),
          const SlimeHeading('The Recipe', level: 3),
          const SizedBox(height: 12),
          const SlimeParagraph('The royal chemist, who had been waiting for this moment all her life, wrote it down:'),
          const SizedBox(height: 12),
          SlimeList(
            ordered: true,
            items: [
              const Text('Melt the pot down at sunrise, stirring clockwise.'),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Add a pinch of glitter and set '),
                    SlimeInlineCode.span('wobble: SlimeWobble.jelly'),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              const Text('Pour it into the shape of a giant button.'),
              const Text('Press it. Repeatedly. For science.'),
            ],
          ),
          const SizedBox(height: 30),
          const SlimeHeading('Happily Ever After', level: 3),
          const SizedBox(height: 12),
          const SlimeParagraph(
            'The giant button squished so satisfyingly that the whole kingdom lined up to press it, and the '
            'laughter it caused was more than enough to keep everyone bouncing. The moral of the story is: '
            'never underestimate the power of a good squish.',
          ),
        ],
      ),
    );
  }
}

class _Headings extends StatelessWidget {
  const _Headings();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SlimeHeading('Heading 1'),
        SizedBox(height: 12),
        SlimeHeading('Heading 2', level: 2),
        SizedBox(height: 12),
        SlimeHeading('Heading 3', level: 3),
        SizedBox(height: 8),
        SlimeHeading('Heading 4', level: 4),
        SizedBox(height: 24),
        SlimeHeading('Holographic', holo: true),
        SizedBox(height: 8),
        SlimeHeading('Holographic, level 3, no groove', level: 3, holo: true),
      ],
    );
  }
}

class _TextStyles extends StatelessWidget {
  const _TextStyles();

  @override
  Widget build(BuildContext context) {
    Widget row(String name, Widget sample) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 104, child: Padding(padding: const EdgeInsets.only(top: 3), child: DemoCaption(name))),
              Expanded(child: sample),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row('Lead', const SlimeLead('A modal dialog that interrupts the user with important content.')),
        row('Paragraph', const SlimeParagraph('The king, seeing how much happier his subjects were, repealed the tax.')),
        row('Large', const SlimeLarge('Are you absolutely sure?')),
        row('Small', const SlimeSmall('Email address')),
        row('Muted', const SlimeMuted('Enter your email address.')),
        row(
          'Inline code',
          SlimeParagraph.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Read the theme with '),
                SlimeInlineCode.span('SlimeTheme.of(context)'),
                const TextSpan(text: ' anywhere below a '),
                SlimeInlineCode.span('SlimeApp'),
                const TextSpan(text: '.'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
