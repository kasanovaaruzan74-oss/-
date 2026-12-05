import 'package:flutter/widgets.dart';

import 'data/repository.dart';
import 'deanflow_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(DeanFlowApp(repository: createDeanFlowRepository()));
}
