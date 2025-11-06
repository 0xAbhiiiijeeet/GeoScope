import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:math';
class Helpers {
  static String formatNumber(double value, {int decimals = 1}) {
    return value.toStringAsFixed(decimals);
  }
  static String formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 0);
    return formatter.format(amount);
  }
  static String formatDate(DateTime date) {
    return DateFormat('MMM dd, yyyy').format(date);
  }
  static String formatDateTime(DateTime date) {
    return DateFormat('MMM dd, yyyy - HH:mm').format(date);
  }
  static String formatRelativeTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }
  static double calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371000; // meters
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);
    final double a = (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2));
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }
  static double _toRadians(double degrees) {
    return degrees * (pi / 180);
  }
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()}m';
    } else {
      return '${(meters / 1000).toStringAsFixed(1)}km';
    }
  }
  static Color getScoreColor(double score) {
    if (score >= 80) {
      return const Color(0xFF10B981); // Green
    } else if (score >= 70) {
      return const Color(0xFF3B82F6); // Blue
    } else if (score >= 60) {
      return const Color(0xFF8B5CF6); // Purple
    } else if (score >= 50) {
      return const Color(0xFFF59E0B); // Amber
    } else if (score >= 40) {
      return const Color(0xFFF97316); // Orange
    } else {
      return const Color(0xFFEF4444); // Red
    }
  }
  static void showSnackbar(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
  static bool isValidLatitude(double lat) {
    return lat >= -90 && lat <= 90;
  }
  static bool isValidLongitude(double lng) {
    return lng >= -180 && lng <= 180;
  }
  static String truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
  static double calculateStdDev(List<double> values) {
    if (values.isEmpty) return 0.0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values.map((v) => pow(v - mean, 2)).reduce((a, b) => a + b) /
            values.length;
    return sqrt(variance);
  }
  static IconData getFactorIcon(String factorType) {
    switch (factorType.toLowerCase()) {
      case 'foottraffic':
        return Icons.directions_walk;
      case 'safety':
        return Icons.security;
      case 'competition':
        return Icons.store;
      case 'accessibility':
        return Icons.directions_transit;
      default:
        return Icons.info;
    }
  }
  static String getFactorLabel(String factorType) {
    switch (factorType.toLowerCase()) {
      case 'foottraffic':
        return 'Foot Traffic';
      case 'safety':
        return 'Safety';
      case 'competition':
        return 'Competition';
      case 'accessibility':
        return 'Accessibility';
      default:
        return factorType;
    }
  }
  static void debounce(VoidCallback callback,
      {Duration delay = const Duration(milliseconds: 500)}) {
    Future.delayed(delay, callback);
  }
}