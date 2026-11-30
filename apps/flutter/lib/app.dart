import 'package:flutter/material.dart';

import 'app_routes.dart';
import 'features/home/home_screen.dart';
import 'features/routes/bus_detail_screen.dart';
import 'features/routes/bus_list_screen.dart';
import 'features/stops/stop_detail_screen.dart';
import 'features/stops/stops_screen.dart';
import 'theme/app_theme.dart';

class WonjuBusApp extends StatelessWidget {
  const WonjuBusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '원주 버스 시간표',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      initialRoute: AppRoutes.home,
      onGenerateRoute: _onGenerateRoute,
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.home:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
      case AppRoutes.stops:
        return MaterialPageRoute(
          builder: (_) => const StopsScreen(),
          settings: settings,
        );
      case AppRoutes.stopDetail:
        final stopName = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          builder: (_) => StopDetailScreen(stopName: stopName),
          settings: settings,
        );
      case AppRoutes.buses:
        return MaterialPageRoute(
          builder: (_) => const BusListScreen(),
          settings: settings,
        );
      case AppRoutes.busDetail:
        // 인자는 노선 번호 또는 (노선 번호, 출발 종점).
        final args = settings.arguments;
        final routeNumber = args is (String, String)
            ? args.$1
            : args as String? ?? '';
        final initialStop = args is (String, String) ? args.$2 : null;
        return MaterialPageRoute(
          builder: (_) => BusDetailScreen(
            routeNumber: routeNumber,
            initialStop: initialStop,
          ),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => const _UnknownRouteScreen(),
          settings: settings,
        );
    }
  }
}

class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('페이지를 찾을 수 없습니다')),
      body: const Center(child: Text('요청하신 페이지가 존재하지 않습니다.')),
    );
  }
}
