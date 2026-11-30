import 'package:material_ui/material_ui.dart';

import 'aplicativo/dependencias.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await montarAplicativo());
}
