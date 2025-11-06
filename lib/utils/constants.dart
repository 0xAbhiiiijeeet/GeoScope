class AppConstants {
  static const String appName = 'GeoScope';
  static const String appVersion = '1.0.0';
  static const double minScore = 0.0;
  static const double maxScore = 100.0;
  static String getScoreLabel(double score) {
    if (score >= 80) return 'Excellent';
    if (score >= 70) return 'Very Good';
    if (score >= 60) return 'Good';
    if (score >= 50) return 'Fair';
    if (score >= 40) return 'Below Average';
    return 'Poor';
  }
  static const double footTrafficWeight = 0.30;
  static const double safetyWeight = 0.20;
  static const double competitionWeight = 0.25;
  static const double accessibilityWeight = 0.25;
  static const double analysisRadiusMeters = 2000.0; // 2km
  static const double competitionRadiusMeters = 1000.0; // 1km
  static const double nearbyRadiusMeters = 200.0; // 200m
  static const double defaultZoom = 15.0;
  static const double defaultLat = 43.6532;
  static const double defaultLng = -79.3832; // Toronto default
  static const List<Map<String, String>> businessTypes = [
    {'value': 'retail_store', 'label': 'Retail Store'},
    {'value': 'restaurant', 'label': 'Restaurant'},
    {'value': 'cafe', 'label': 'Café'},
    {'value': 'gym', 'label': 'Gym'},
    {'value': 'salon', 'label': 'Salon / Spa'},
    {'value': 'coworking', 'label': 'Co-working Space'},
    {'value': 'pharmacy', 'label': 'Pharmacy'},
    {'value': 'bakery', 'label': 'Bakery'},
    {'value': 'bookstore', 'label': 'Bookstore'},
    {'value': 'clothing_store', 'label': 'Clothing Store'},
    {'value': 'electronics', 'label': 'Electronics Store'},
    {'value': 'grocery', 'label': 'Grocery Store'},
    {'value': 'office', 'label': 'Office Space'},
  ];
  static const List<String> footTrafficPOIs = [
    'shopping_mall',
    'restaurant',
    'cafe',
    'transit_station',
    'tourist_attraction',
    'movie_theater',
    'gym',
    'park',
  ];
  static const List<String> safetyPositivePOIs = [
    'police',
    'hospital',
    'fire_station',
    'pharmacy',
  ];
  static const List<String> safetyNegativePOIs = [
    'bar',
    'night_club',
    'liquor_store',
  ];
  static const List<String> transitTypes = [
    'bus_station',
    'subway_station',
    'train_station',
    'transit_station',
    'light_rail_station',
  ];
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration shortTimeout = Duration(seconds: 10);
  static const Duration cacheDuration = Duration(hours: 24);
  static const double borderRadius = 16.0;
  static const double cardElevation = 4.0;
  static const double iconSize = 24.0;
  static const double largeIconSize = 48.0;
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 400);
  static const Duration longAnimation = Duration(milliseconds: 600);
  static const double scoreMeterSize = 200.0;
  static const double scoreMeterStrokeWidth = 20.0;
  static const int historyPageSize = 20;
  static const int maxHistoryItems = 100;
}
class ApiEndpoints {
  static const String analyzeLocation = '/functions/v1/analyze-location';
  static const String analyzeWithAI = '/functions/v1/analyze-with-ai';
  static const String getHistory = '/rest/v1/analysis_history';
}