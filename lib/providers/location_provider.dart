import 'package:flutter/foundation.dart';
import '../models/location_model.dart';
import '../services/google_maps_service.dart';
class LocationProvider with ChangeNotifier {
  final GoogleMapsService _mapsService = GoogleMapsService.instance;
  LocationModel? _currentLocation;
  String? _selectedBusinessType;
  bool _isLoading = false;
  String? _error;
  LocationModel? get currentLocation => _currentLocation;
  String? get selectedBusinessType => _selectedBusinessType;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasLocation => _currentLocation != null;
  void setBusinessType(String businessType) {
    _selectedBusinessType = businessType;
    notifyListeners();
  }
  Future<void> getCurrentLocation() async {
    try {
      _setLoading(true);
      _clearError();
      final position = await _mapsService.getCurrentLocation();
      final address = await _mapsService.getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      );
      _currentLocation = LocationModel(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
        businessType: _selectedBusinessType,
      );
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to get current location: ${e.toString()}');
      _setLoading(false);
    }
  }
  Future<void> setLocationFromCoordinates(
      double latitude, double longitude) async {
    try {
      _setLoading(true);
      _clearError();
      final address = await _mapsService.getAddressFromCoordinates(
        latitude,
        longitude,
      );
      _currentLocation = LocationModel(
        latitude: latitude,
        longitude: longitude,
        address: address,
        businessType: _selectedBusinessType,
      );
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to get address: ${e.toString()}');
      _setLoading(false);
    }
  }
  Future<void> setLocationFromAddress(String address) async {
    try {
      _setLoading(true);
      _clearError();
      final position = await _mapsService.getCoordinatesFromAddress(address);
      if (position == null) {
        _setError('Address not found');
        _setLoading(false);
        return;
      }
      _currentLocation = LocationModel(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
        businessType: _selectedBusinessType,
      );
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to find address: ${e.toString()}');
      _setLoading(false);
    }
  }
  void updateLocationBusinessType(String businessType) {
    if (_currentLocation != null) {
      _currentLocation = _currentLocation!.copyWith(
        businessType: businessType,
      );
      _selectedBusinessType = businessType;
      notifyListeners();
    }
  }
  void clearLocation() {
    _currentLocation = null;
    _clearError();
    notifyListeners();
  }
  Future<bool> checkLocationPermission() async {
    return await _mapsService.hasLocationPermission();
  }
  Future<bool> requestLocationPermission() async {
    return await _mapsService.requestLocationPermission();
  }
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
  void _setError(String message) {
    _error = message;
    notifyListeners();
  }
  void _clearError() {
    _error = null;
  }
  void reset() {
    _currentLocation = null;
    _selectedBusinessType = null;
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}