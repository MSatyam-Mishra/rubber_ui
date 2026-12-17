import 'package:flutter/widgets.dart';
import 'package:slime_ui/slime_ui.dart';

import '../gallery.dart';

const Demo avatarDemo = Demo(
  name: 'Avatar',
  group: 'Display',
  description: 'An image element with a fallback for representing the user. Images are encased in rubber; '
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
            SlimeAvatar(image: NetworkImage('https://github.com/flutter.png'), name: 'Flutter', size: 72),
            SlimeAvatar(image: NetworkImage('https://github.com/dart-lang.png'), name: 'Dart', size: 60),
            SlimeAvatar(name: 'Ada Lovelace', size: 56),
            SlimeAvatar(name: 'Grace Hopper', size: 48),
            SlimeAvatar(name: 'Alan Turing', size: 40),
            SlimeAvatar(name: 'Linus', size: 32),
          ],
        ),
      ),
      DemoSection(
        title: 'Group',
        description: 'Hover the group to spread it. Shows at most 5 and a +N bubble.',
        child: Align(
          alignment: Alignment.centerLeft,
          child: SlimeAvatarGroup(
            size: 48,
            max: 5,
            children: [
              SlimeAvatar(name: 'Margaret Hamilton'),
              SlimeAvatar(name: 'Katherine Johnson'),
              SlimeAvatar(name: 'Dennis Ritchie'),
              SlimeAvatar(name: 'Barbara Liskov'),
              SlimeAvatar(name: 'Ken Thompson'),
              SlimeAvatar(name: 'Radia Perlman'),
              SlimeAvatar(name: 'Tim Berners-Lee'),
            ],
          ),
        ),
      ),
    ],
  );
}
