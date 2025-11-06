import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../utils/constants.dart';
class MapView extends StatefulWidget {
  final double latitude;
  final double longitude;
  final Function(LatLng)? onMapTap;
  final bool showCircle;
  final Set<Marker>? markers;
  const MapView({
    super.key,
    required this.latitude,
    required this.longitude,
    this.onMapTap,
    this.showCircle = false,
    this.markers,
  });
  @override
  State<MapView> createState() => _MapViewState();
}
class _MapViewState extends State<MapView> {
  GoogleMapController? _controller;
  Set<Circle> _circles = {};
  @override
  void initState() {
    super.initState();
    _updateCircle();
  }
  @override
  void didUpdateWidget(MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude ||
        oldWidget.showCircle != widget.showCircle) {
      _updateCircle();
      _animateToLocation();
    }
  }
  void _updateCircle() {
    if (widget.showCircle) {
      _circles = {
        Circle(
          circleId: const CircleId('analysis_radius'),
          center: LatLng(widget.latitude, widget.longitude),
          radius: AppConstants.analysisRadiusMeters,
          fillColor: Colors.blue.withValues(alpha: 0.1),
          strokeColor: Colors.blue.withValues(alpha: 0.5),
          strokeWidth: 2,
        ),
      };
    } else {
      _circles = {};
    }
  }
  void _animateToLocation() {
    _controller?.animateCamera(
      CameraUpdate.newLatLng(
        LatLng(widget.latitude, widget.longitude),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    const String darkMapStyle = '''
      [
        {
          "elementType": "geometry",
          "stylers": [{"color": "#212121"}]
        },
        {
          "elementType": "labels.icon",
          "stylers": [{"visibility": "off"}]
        },
        {
          "elementType": "labels.text.fill",
          "stylers": [{"color": "#757575"}]
        },
        {
          "elementType": "labels.text.stroke",
          "stylers": [{"color": "#212121"}]
        },
        {
          "featureType": "administrative",
          "elementType": "geometry",
          "stylers": [{"color": "#757575"}]
        },
        {
          "featureType": "poi",
          "elementType": "labels.text.fill",
          "stylers": [{"color": "#757575"}]
        },
        {
          "featureType": "poi.park",
          "elementType": "geometry",
          "stylers": [{"color": "#181818"}]
        },
        {
          "featureType": "road",
          "elementType": "geometry.fill",
          "stylers": [{"color": "#2c2c2c"}]
        },
        {
          "featureType": "road",
          "elementType": "labels.text.fill",
          "stylers": [{"color": "#8a8a8a"}]
        },
        {
          "featureType": "water",
          "elementType": "geometry",
          "stylers": [{"color": "#000000"}]
        }
      ]
    ''';
    return GoogleMap(
      style: darkMapStyle,
      initialCameraPosition: CameraPosition(
        target: LatLng(widget.latitude, widget.longitude),
        zoom: AppConstants.defaultZoom,
      ),
      onMapCreated: (controller) {
        _controller = controller;
      },
      onTap: widget.onMapTap,
      markers: widget.markers ?? {},
      circles: _circles,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
    );
  }
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}