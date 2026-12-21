import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../gallery.dart';

const Demo avatarDemo = Demo(
  name: 'Avatar',
  group: 'Display',
  description:
      'An image element with a fallback for representing the user. Images are encased in rubber; '
      'initials sit on rubber discs.',
  builder: _build,
);

Widget _build(BuildContext context) {
  return const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DemoSection(
        title: 'Sizes and fallbacks',
        child: DemoWrap(
          spacing: 18,
          children: [
            RubberAvatar(
              image: NetworkImage('https://github.com/flutter.png'),
              name: 'Flutter',
              size: 72,
            ),
            RubberAvatar(
              image: NetworkImage('https://github.com/dart-lang.png'),
              name: 'Dart',
              size: 60,
            ),
            RubberAvatar(name: 'Ada Lovelace', size: 56),
            RubberAvatar(name: 'Grace Hopper', size: 48),
            RubberAvatar(name: 'Alan Turing', size: 40),
            RubberAvatar(name: 'Linus', size: 32),
          ],
        ),
      ),
      DemoSection(
        title: 'Group',
        description:
            'Hover the group to spread it. Shows at most 5 and a +N bubble.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: RubberAvatarGroup(
            size: 48,
            max: 5,
            children: [
              RubberAvatar(name: 'Margaret Hamilton'),
              RubberAvatar(name: 'Katherine Johnson'),
              RubberAvatar(name: 'Dennis Ritchie'),
              RubberAvatar(name: 'Barbara Liskov'),
              RubberAvatar(name: 'Ken Thompson'),
              RubberAvatar(name: 'Radia Perlman'),
              RubberAvatar(name: 'Tim Berners-Lee'),
            ],
          ),
        ),
      ),
    ],
  );
}
