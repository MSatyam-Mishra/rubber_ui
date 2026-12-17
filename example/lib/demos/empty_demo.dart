import 'package:flutter/widgets.dart';

import '../gallery.dart';

const Demo emptyDemo = Demo(
  name: 'Empty',
  group: 'Display',
  description: 'Coming soon.',
  builder: _build,
);

Widget _build(BuildContext context) => const DemoPlaceholder();
