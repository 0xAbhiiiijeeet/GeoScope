import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../core/theme.dart';
import '../providers/location_provider.dart';
import '../providers/score_provider.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';
import '../widgets/map_view.dart';
import '../services/places_service.dart';
import 'report_screen.dart';
import 'history_screen.dart';
import 'auth/login_screen.dart';
import 'profile_screen.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  LatLng? _selectedLocation;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final PlacesService _placesService = PlacesService.instance;
  List<PlaceSuggestion> _suggestions = [];
  bool _showSuggestions = false;
  bool _isSearching = false;
  @override
  void initState() {
    super.initState();
    _checkAndRequestLocationPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LocationProvider>().addListener(_updateSearchField);
    });
  }
  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    context.read<LocationProvider>().removeListener(_updateSearchField);
    super.dispose();
  }
  void _updateSearchField() {
    final locationProvider = context.read<LocationProvider>();
    if (locationProvider.currentLocation?.address != null && !_searchFocusNode.hasFocus) {
      _searchController.text = locationProvider.currentLocation!.address!;
    }
  }
  Future<void> _checkAndRequestLocationPermission() async {
    final locationProvider = context.read<LocationProvider>();
    final hasPermission = await locationProvider.checkLocationPermission();
    if (!hasPermission && mounted) {
      final granted = await locationProvider.requestLocationPermission();
      if (!granted && mounted) {
        Helpers.showSnackbar(
          context,
          'Location permission is required for full functionality',
          isError: true,
        );
      }
    }
  }
  void _onMapTap(LatLng position) {
    setState(() {
      _selectedLocation = position;
      _showSuggestions = false;
    });
    context.read<LocationProvider>().setLocationFromCoordinates(
          position.latitude,
          position.longitude,
        );
  }
  Future<void> _getCurrentLocation() async {
    final locationProvider = context.read<LocationProvider>();
    await locationProvider.getCurrentLocation();
    if (locationProvider.currentLocation != null) {
      setState(() {
        _selectedLocation = LatLng(
          locationProvider.currentLocation!.latitude,
          locationProvider.currentLocation!.longitude,
        );
      });
    }
    if (locationProvider.error != null && mounted) {
      Helpers.showSnackbar(
        context,
        locationProvider.error!,
        isError: true,
      );
    }
  }
  Future<void> _onSearchChanged(String query) async {
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }
    setState(() {
      _isSearching = true;
    });
    try {
      final suggestions = await _placesService.getAutocompleteSuggestions(query);
      setState(() {
        _suggestions = suggestions;
        _showSuggestions = true;
        _isSearching = false;
      });
    } catch (e) {
      setState(() {
        _isSearching = false;
      });
    }
  }
  Future<void> _onSuggestionSelected(PlaceSuggestion suggestion) async {
    setState(() {
      _showSuggestions = false;
      _isSearching = true;
      _searchController.text = suggestion.description;
    });
    _searchFocusNode.unfocus();
    try {
      final details = await _placesService.getPlaceDetails(suggestion.placeId);
      final newLocation = LatLng(details.latitude, details.longitude);
      setState(() {
        _selectedLocation = newLocation;
        _isSearching = false;
      });
      if (mounted) {
        context.read<LocationProvider>().setLocationFromCoordinates(
              details.latitude,
              details.longitude,
            );
      }
    } catch (e) {
      setState(() {
        _isSearching = false;
      });
      if (mounted) {
        Helpers.showSnackbar(
          context,
          'Failed to get location details',
          isError: true,
        );
      }
    }
  }
  Future<void> _analyzeLocation() async {
    final locationProvider = context.read<LocationProvider>();
    final scoreProvider = context.read<ScoreProvider>();
    if (locationProvider.currentLocation == null) {
      Helpers.showSnackbar(
        context,
        'Please select a location first',
        isError: true,
      );
      return;
    }
    if (locationProvider.selectedBusinessType == null) {
      Helpers.showSnackbar(
        context,
        'Please select a business type',
        isError: true,
      );
      return;
    }
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Analyzing location with AI...'),
                ],
              ),
            ),
          ),
        ),
      );
    }
    await scoreProvider.analyzeLocationWithAI(locationProvider.currentLocation!);
    if (mounted) {
      Navigator.pop(context); // Close loading dialog
      if (scoreProvider.error != null) {
        Helpers.showSnackbar(context, scoreProvider.error!, isError: true);
      } else if (scoreProvider.currentReport != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReportScreen(
              report: scoreProvider.currentReport,
            ),
          ),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final screens = [
      _buildMapScreen(),
      const ReportScreen(),
      const HistoryScreen(),
    ];
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          border: Border(
            top: BorderSide(
              color: AppTheme.darkBorder,
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: AppTheme.primaryColor,
          unselectedItemColor: AppTheme.textSecondary,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.map),
              label: 'Map',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics),
              label: 'Report',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history),
              label: 'History',
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildMapScreen() {
    return Consumer<LocationProvider>(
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
        return LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;
            final isSmallScreen = screenHeight < 700;
            return Stack(
              children: [
                MapView(
                  latitude: location.latitude,
                  longitude: location.longitude,
                  onMapTap: _onMapTap,
                  markers: markers,
                ),
                SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: AppTheme.glassDecoration(),
                        child: Row(
                          children: [
                            Text(
                              AppConstants.appName,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Spacer(),
                            _buildProfileButton(),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: AppTheme.glassDecoration(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onChanged: _onSearchChanged,
                              onTap: () {
                                if (_suggestions.isNotEmpty) {
                                  setState(() {
                                    _showSuggestions = true;
                                  });
                                }
                              },
                              decoration: InputDecoration(
                                hintText: 'Search location or tap on map',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _isSearching
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        ),
                                      )
                                    : _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {
                                                _suggestions = [];
                                                _showSuggestions = false;
                                              });
                                            },
                                          )
                                        : null,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                            ),
                            if (_showSuggestions && _suggestions.isNotEmpty)
                              Container(
                                constraints: BoxConstraints(
                                  maxHeight: isSmallScreen ? 150 : 200,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: AppTheme.darkBorder,
                                    ),
                                  ),
                                ),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  itemCount: _suggestions.length,
                                  separatorBuilder: (context, index) => Divider(
                                    height: 1,
                                    color: AppTheme.darkBorder,
                                  ),
                                  itemBuilder: (context, index) {
                                    final suggestion = _suggestions[index];
                                    return ListTile(
                                      dense: true,
                                      leading: const Icon(
                                        Icons.location_on,
                                        size: 20,
                                        color: AppTheme.primaryColor,
                                      ),
                                      title: Text(
                                        suggestion.description,
                                        style: const TextStyle(fontSize: 14),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      onTap: () => _onSuggestionSelected(suggestion),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        decoration: AppTheme.glassDecoration(),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: locationProvider.selectedBusinessType,
                            hint: const Text('Select Business Type'),
                            isExpanded: true,
                            dropdownColor: AppTheme.darkCard,
                            items: AppConstants.businessTypes.map((type) {
                              return DropdownMenuItem(
                                value: type['value'],
                                child: Text(type['label']!),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                locationProvider.setBusinessType(value);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: FloatingActionButton(
                          heroTag: 'location',
                          onPressed: _getCurrentLocation,
                          backgroundColor: AppTheme.darkCard,
                          mini: isSmallScreen,
                          child: locationProvider.isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _analyzeLocation,
                          style: ElevatedButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              vertical: isSmallScreen ? 16 : 20,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.analytics),
                          label: const Text('Analyze Location'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
  Widget _buildProfileButton() {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return GestureDetector(
          onTap: () {
            if (authProvider.isAuthenticated) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ProfileScreen(),
                ),
              );
            } else {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const LoginScreen(),
                ),
              );
            }
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.primaryColor.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: Center(
              child: authProvider.isAuthenticated
                  ? (authProvider.userProfile?.avatarUrl != null
                      ? ClipOval(
                          child: Image.network(
                            authProvider.userProfile!.avatarUrl!,
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Text(
                                authProvider.userProfile!.initials,
                                style: const TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              );
                            },
                          ),
                        )
                      : Text(
                          authProvider.userProfile!.initials,
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ))
                  : const Icon(
                      Icons.person_outline,
                      color: AppTheme.primaryColor,
                      size: 18,
                    ),
            ),
          ),
        );
      },
    );
  }
}