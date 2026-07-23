import '../constants/api_constants.dart';
import '../models/farmer_model.dart';
import '../services/api_service.dart';

/// Admin / Super Admin farmer-approval workflow.
class FarmerRepository {
  final ApiService _api = ApiService.instance;

  Future<List<FarmerModel>> listFarmers({String? status}) async {
    final list = await _api.get<List<dynamic>>(
      ApiConstants.farmers,
      (d) => d as List<dynamic>,
      query: status != null ? {'status': status} : null,
    );
    return list.map((e) => FarmerModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> approve(int farmerId) async {
    await _api.post<void>('${ApiConstants.farmers}/$farmerId/approve', (_) {});
  }

  Future<void> reject(int farmerId, {String? reason}) async {
    await _api.post<void>('${ApiConstants.farmers}/$farmerId/reject', (_) {}, body: {'reason': reason ?? ''});
  }

  Future<FarmerModel> myProfile() async {
    final data = await _api.get<Map<String, dynamic>>(ApiConstants.myFarmerProfile, (d) => d as Map<String, dynamic>);
    return FarmerModel.fromJson(data['farmer'] as Map<String, dynamic>);
  }
}
