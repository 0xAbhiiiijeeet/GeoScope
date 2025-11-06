import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
class PlacesService {
  static PlacesService? _instance;
  PlacesService._();
  static PlacesService get instance {
    _instance ??= PlacesService._();
    return _instance!;
  }
  final String _apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
  Future<List<PlaceSuggestion>> getAutocompleteSuggestions(String input) async {
    if (input.isEmpty) return [];
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=$input&key=$_apiKey',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final predictions = data['predictions'] as List;
        return predictions
            .map((pred) => PlaceSuggestion(
                  placeId: pred['place_id'],
                  description: pred['description'],
                ))
            .toList();
      } else {
        throw Exception('Failed to fetch autocomplete suggestions');
      }
    } catch (e) {
      throw Exception('Error fetching suggestions: $e');
    }
  }
  Future<PlaceDetails> getPlaceDetails(String placeId) async {
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&fields=geometry,formatted_address&key=$_apiKey',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final result = data['result'];
        final geometry = result['geometry'];
        final location = geometry['location'];
        return PlaceDetails(
          latitude: location['lat'],
          longitude: location['lng'],
          address: result['formatted_address'],
        );
      } else {
        throw Exception('Failed to fetch place details');
      }
    } catch (e) {
      throw Exception('Error fetching place details: $e');
    }
  }
}
class PlaceSuggestion {
  final String placeId;
  final String description;
  PlaceSuggestion({
    required this.placeId,
    required this.description,
  });
}
class PlaceDetails {
  final double latitude;
  final double longitude;
  final String address;
  PlaceDetails({
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}