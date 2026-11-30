import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wonju_bus_flutter/data/favorites.dart';
import 'package:wonju_bus_flutter/features/home/home_screen.dart';
import 'package:wonju_bus_flutter/features/routes/bus_detail_screen.dart';
import 'package:wonju_bus_flutter/features/stops/stop_detail_screen.dart';
import 'package:wonju_bus_flutter/theme/app_theme.dart';
import 'home_layout_test.dart' show repository;

/// 접근성 트리의 모든 문자열 속성을 모은다.
List<String> semanticsStrings(WidgetTester tester) {
  final result = <String>[];
  void visit(SemanticsNode node) {
    final data = node.getSemanticsData();
    result
      ..add(data.label)
      ..add(data.value)
      ..add(data.hint)
      ..add(data.tooltip);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(find.byType(Scaffold).first));
  return result;
}

Widget app(Widget home) =>
    MaterialApp(theme: buildTheme(Brightness.light), home: home);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('검색창에 포커스만 있고 비어 있으면 즐겨찾기가 계속 보인다', (tester) async {
    SharedPreferences.setMockInitialValues({
      'favorites.v2': [
        jsonEncode(['route', '2', '관설동']),
      ],
    });
    final saved = Favorites.instance;
    await saved.load();
    addTearDown(() async {
      for (final f in saved.entries) {
        await saved.toggle(f.kind, f.name);
      }
    });
    await tester.pumpWidget(app(HomeScreen(repository: repository())));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    expect(find.text('즐겨찾기'), findsOneWidget);
    // 글을 쓰면 접히고, 다시 지우면(포커스 유지) 돌아온다.
    await tester.enterText(find.byType(TextField), '2');
    await tester.pumpAndSettle();
    expect(find.text('즐겨찾기'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('즐겨찾기'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('접근성 트리에 WORD JOINER(U+2060)가 없다', (tester) async {
    final handle = tester.ensureSemantics();
    final screens = <String, Widget>{
      'home': HomeScreen(repository: repository()),
      'route': BusDetailScreen(routeNumber: '2', repository: repository()),
      'terminal': StopDetailScreen(
        stopName: '관설동',
        repository: repository(),
        initialDay: 1,
      ),
    };
    for (final entry in screens.entries) {
      await tester.pumpWidget(app(entry.value));
      await tester.pumpAndSettle();
      final strings = semanticsStrings(tester);
      expect(strings.any((s) => s.contains('관설동')), isTrue, reason: entry.key);
      expect(strings.where((s) => s.contains('⁠')), isEmpty, reason: entry.key);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    handle.dispose();
  });
}
