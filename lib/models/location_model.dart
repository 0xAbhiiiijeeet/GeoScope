class LocationModel {
  final double latitude;
  final double longitude;
  final String? address;
  final String? businessType;
  LocationModel({
    required this.latitude,
    required this.longitude,
    this.address,
    this.businessType,
  });
  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      latitude: (json['lat'] ?? json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['lng'] ?? json['longitude'] ?? 0.0).toDouble(),
      address: json['address'] as String?,
      businessType: json['businessType'] ?? json['business_type'] as String?,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'lat': latitude,
      'lng': longitude,
      'address': address,
      'businessType': businessType,
    };
  }
  LocationModel copyWith({
    double? latitude,
    double? longitude,
    String? address,
    String? businessType,
  }) {
    return LocationModel(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      businessType: businessType ?? this.businessType,
    );
  }
  @override
  String toString() {
    return 'LocationModel(lat: $latitude, lng: $longitude, address: $address, businessType: $businessType)';
  }
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LocationModel &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.address == address &&
        other.businessType == businessType;
  }
  @override
  int get hashCode {
    return latitude.hashCode ^
        longitude.hashCode ^
        (address?.hashCode ?? 0) ^
        (businessType?.hashCode ?? 0);
  }
}