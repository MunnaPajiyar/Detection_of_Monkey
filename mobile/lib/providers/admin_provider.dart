import 'package:flutter/material.dart';
import '../models/device_model.dart';
import '../models/farmer_model.dart';
import '../repositories/device_repository.dart';
import '../repositories/farmer_repository.dart';

/// Admin / Super Admin only: farmer approval queue + registered device list.
class AdminProvider extends ChangeNotifier {
  final FarmerRepository _farmerRepo = FarmerRepository();
  final DeviceRepository _deviceRepo = DeviceRepository();

  List<FarmerModel> pendingFarmers = [];
  List<DeviceModel> devices = [];
  bool isLoading = false;
  String? errorMessage;

  Future<void> loadAll() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      pendingFarmers = await _farmerRepo.listFarmers(status: 'pending');
      devices = await _deviceRepo.listDevices();
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> approveFarmer(int farmerId) async {
    await _farmerRepo.approve(farmerId);
    pendingFarmers.removeWhere((f) => f.id == farmerId);
    notifyListeners();
  }

  Future<void> rejectFarmer(int farmerId, {String? reason}) async {
    await _farmerRepo.reject(farmerId, reason: reason);
    pendingFarmers.removeWhere((f) => f.id == farmerId);
    notifyListeners();
  }
}
