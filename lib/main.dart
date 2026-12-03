import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'router.dart';

void main() {
  runApp(ProviderScope(child: DarkhwastApp(router: createRouter())));
}
