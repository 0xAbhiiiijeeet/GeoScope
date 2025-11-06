import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../core/theme.dart';
import '../providers/location_provider.dart';
import '../utils/constants.dart';
import '../widgets/map_view.dart';
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}
class _MapScreenState extends State<MapScreen> {
  LatLng? _selectedLocation;
  void _onMapTap(LatLng position) {
    setState(() {
      _selectedLocation = position;
    });
    context.read<LocationProvider>().setLocationFromCoordinates(
          position.latitude,
          position.longitude,
        );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Location'),
      ),
      body: Consumer<LocationProvider>(
        builder: (context, locationProvider, child) {
          final location = _selectedLocation ??
              (locationProvider.currentLocation != null
                  ? LatLng(
                      locationProvider.currentLocation!.latitude,
                      locationProvider.currentLocation!.longitude,
                    )
                  : const LatLng(
                      AppConstants.defaultLat,
                      AppConstants.defaultLng,
                    ));
          final markers = _selectedLocation != null
              ? {
                  Marker(
                    markerId: const MarkerId('selected'),
                    position: _selectedLocation!,
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueBlue,
                    ),
                  ),
                }
              : <Marker>{};
          return Stack(
            children: [
              MapView(
                latitude: location.latitude,
                longitude: location.longitude,
                onMapTap: _onMapTap,
                markers: markers,
              ),
              if (locationProvider.currentLocation != null)
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.glassDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selected Location',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          locationProvider.currentLocation!.address ??
                              'Unknown',
                          style: Theme.of(context).textTheme.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}