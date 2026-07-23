class FarmerModel {
  final int id;
  final String publicId;
  final String farmName;
  final String? address;
  final String? province;
  final String? district;
  final String? municipality;
  final String? ward;
  final String status;
  final String? fullName;
  final String? phoneNumber;
  final String? email;

  FarmerModel({
    required this.id,
    required this.publicId,
    required this.farmName,
    this.address,
    this.province,
    this.district,
    this.municipality,
    this.ward,
    required this.status,
    this.fullName,
    this.phoneNumber,
    this.email,
  });

  factory FarmerModel.fromJson(Map<String, dynamic> json) {
    return FarmerModel(
      id: json['id'] as int,
      publicId: json['public_id'] as String? ?? '',
      farmName: json['farm_name'] as String? ?? '',
      address: json['address'] as String?,
      province: json['province'] as String?,
      district: json['district'] as String?,
      municipality: json['municipality'] as String?,
      ward: json['ward'] as String?,
      status: json['status'] as String? ?? 'pending',
      fullName: json['full_name'] as String?,
      phoneNumber: json['phone_number'] as String?,
      email: json['email'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'public_id': publicId,
        'farm_name': farmName,
        'address': address,
        'province': province,
        'district': district,
        'municipality': municipality,
        'ward': ward,
        'status': status,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'email': email,
      };
}
