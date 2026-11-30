import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/data/bus_repository.dart';
import 'package:wonju_bus_flutter/models/bus_models.dart';
import 'package:wonju_bus_flutter/features/home/home_screen.dart';
import 'package:wonju_bus_flutter/features/routes/bus_detail_screen.dart';
import 'package:wonju_bus_flutter/features/stops/stop_detail_screen.dart';
import 'package:wonju_bus_flutter/features/routes/bus_list_screen.dart';
import 'home_layout_test.dart' show data;

class RecoveryRepository extends BusRepository {
  final initial = Completer<List<BusData>>();
  bool recovered = false;
  @override
  Future<List<BusData>> loadAllBusData() => recovered
      ? Future.value(data.values.map(BusData.fromJson).toList())
      : initial.future;
  @override
  Future<List<BusData>> loadRouteVariants(String route) => loadAllBusData();
  @override
  Future<void> refresh() async {
    recovered = true;
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final screen in ['home', 'route', 'stop', 'list']) {
    testWidgets(
      '$screen announces loading and recovers after total load failure',
      (tester) async {
        final repository = RecoveryRepository();
        final widget = switch (screen) {
          'route' => BusDetailScreen(routeNumber: '2', repository: repository),
          'stop' => StopDetailScreen(stopName: '관설동', repository: repository),
          'list' => BusListScreen(repository: repository),
          _ => HomeScreen(repository: repository),
        };
        await tester.pumpWidget(MaterialApp(home: widget));
        await tester.pump();
        final spinner = tester.widget<CircularProgressIndicator>(
          find.byType(CircularProgressIndicator),
        );
        expect(spinner.semanticsLabel, isNotEmpty);
        repository.initial.completeError(
          StateError('Local QA fixture: all sources unavailable'),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('불러오지 못했어요'), findsOneWidget);
        await tester.tap(find.text('다시 불러오기'));
        await tester.pumpAndSettle();
        expect(find.textContaining('불러오지 못했어요'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
