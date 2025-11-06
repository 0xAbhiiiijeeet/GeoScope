import 'package:flutter/material.dart';
import '../screens/home_screen.dart';
import '../screens/map_screen.dart';
import '../screens/report_screen.dart';
import '../screens/history_screen.dart';
import '../models/report_model.dart';
class AppRouter {
  static const String home = '/';
  static const String map = '/map';
  static const String report = '/report';
  static const String history = '/history';
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case map:
        return MaterialPageRoute(builder: (_) => const MapScreen());
      case report:
        final report = settings.arguments as ReportModel?;
        return MaterialPageRoute(
          builder: (_) => ReportScreen(report: report),
        );
      case history:
        return MaterialPageRoute(builder: (_) => const HistoryScreen());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
  static Future<void> navigateToHome(BuildContext context) {
    return Navigator.pushNamedAndRemoveUntil(context, home, (route) => false);
  }
  static Future<void> navigateToMap(BuildContext context) {
    return Navigator.pushNamed(context, map);
  }
  static Future<void> navigateToReport(BuildContext context, ReportModel report) {
    return Navigator.pushNamed(context, AppRouter.report, arguments: report);
  }
  static Future<void> navigateToHistory(BuildContext context) {
    return Navigator.pushNamed(context, history);
  }
  static void goBack(BuildContext context) {
    Navigator.pop(context);
  }
}