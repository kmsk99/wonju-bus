import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/data/holidays-LICENSE.txt',
    );
    yield LicenseEntryWithLineBreaks(['holidays-kr'], license);
  });
  runApp(const WonjuBusApp());
}
