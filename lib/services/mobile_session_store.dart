import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/payroll_banks.dart';
import 'api_client.dart';
import 'device_service.dart';
import '../utils/bank_account_validator.dart';

class MobileSessionStore extends ChangeNotifier {
  static const _bankAccountKey = 'bank_account_number';
  static const _bankNameKey = 'bank_name';

  String userName = '';
  String userPosition = '';
  String userRole = '';
  String userPhone = '';
  bool userPositionIsDriver = false;
  String? profileImageUrl;
  int anketPercent = 0;
  bool canUseAttendance = false;
  bool deviceCanAccess = false;
  String? deviceMessage;
  String bankName = BankAccountValidator.defaultBankName;
  String? bankAccountNumber;
  String? _localBankAccountNumber;

  bool profileLoading = false;
  bool deviceLoading = false;

  DateTime? _lastProfileRefreshAt;
  DateTime? _lastDeviceRefreshAt;
  Future<void>? _profileFuture;
  Future<void>? _deviceFuture;

  static const Duration _profileTtl = Duration(minutes: 2);
  static const Duration _deviceTtl = Duration(seconds: 15);

  String? get effectiveBankAccountNumber {
    if (BankAccountValidator.isValid(_localBankAccountNumber)) {
      return _localBankAccountNumber!.trim();
    }
    if (BankAccountValidator.isValid(bankAccountNumber)) {
      return bankAccountNumber!.trim();
    }
    return null;
  }

  bool get hasValidBankAccount =>
      BankAccountValidator.isValid(effectiveBankAccountNumber);

  bool get isDriverRole {
    final role = userRole.trim().toLowerCase();
    if (role.contains('жолооч') || role.contains('driver')) return true;
    final position = userPosition.trim().toLowerCase();
    if (position.contains('жолооч') || position.contains('driver')) return true;
    return userPositionIsDriver;
  }

  bool get canTapAttendance => deviceCanAccess && canUseAttendance && hasValidBankAccount;

  bool _isFresh(DateTime? at, Duration ttl) {
    if (at == null) return false;
    return DateTime.now().difference(at) < ttl;
  }

  Future<void> hydrateFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final nextName = prefs.getString('user_name') ?? '';
    final nextRole = prefs.getString('user_role') ?? '';
    final nextPhone = prefs.getString('user_phone') ?? '';
    final nextCanAccess = prefs.getBool('device_can_access') ?? false;
    final nextMessage = await ApiClient.deviceStatusMessage();
    final nextLocalBank = prefs.getString(_bankAccountKey);
    final nextBankName =
        prefs.getString(_bankNameKey) ?? BankAccountValidator.defaultBankName;

    final changed =
        nextName != userName ||
        nextRole != userRole ||
        nextPhone != userPhone ||
        nextCanAccess != deviceCanAccess ||
        nextMessage != deviceMessage ||
        nextLocalBank != _localBankAccountNumber ||
        nextBankName != bankName;

    userName = nextName;
    userRole = nextRole;
    userPhone = nextPhone;
    deviceCanAccess = nextCanAccess;
    deviceMessage = nextMessage;
    _localBankAccountNumber = nextLocalBank;
    bankName = nextBankName;

    if (changed) notifyListeners();
  }

  Future<void> setLocalBankAccount({
    required String accountNumber,
    String bank = BankAccountValidator.defaultBankName,
  }) async {
    final trimmed = accountNumber.trim();
    _localBankAccountNumber = trimmed.isEmpty ? null : trimmed;
    bankName = bank.trim().isEmpty ? BankAccountValidator.defaultBankName : bank.trim();
    final prefs = await SharedPreferences.getInstance();
    if (_localBankAccountNumber == null) {
      await prefs.remove(_bankAccountKey);
    } else {
      await prefs.setString(_bankAccountKey, _localBankAccountNumber!);
    }
    await prefs.setString(_bankNameKey, bankName);
    notifyListeners();
  }

  Future<void> refreshProfile({bool force = false}) {
    if (!force && _isFresh(_lastProfileRefreshAt, _profileTtl)) {
      return Future.value();
    }
    if (_profileFuture != null) return _profileFuture!;

    _profileFuture = _doRefreshProfile().whenComplete(() {
      _profileFuture = null;
    });
    return _profileFuture!;
  }

  Future<void> _doRefreshProfile() async {
    profileLoading = true;
    notifyListeners();
    try {
      final response = await ApiClient.get('/api/v1/profile/mobile/me');
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json is Map<String, dynamic>) {
          applyProfilePayload(unwrapApiPayload(json));
          _lastProfileRefreshAt = DateTime.now();
        }
      }
    } catch (_) {
      // Keep last good values.
    } finally {
      profileLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshDeviceStatus({bool force = false}) {
    if (!force && _isFresh(_lastDeviceRefreshAt, _deviceTtl)) {
      return Future.value();
    }
    if (_deviceFuture != null) return _deviceFuture!;

    _deviceFuture = _doRefreshDeviceStatus().whenComplete(() {
      _deviceFuture = null;
    });
    return _deviceFuture!;
  }

  Future<void> _doRefreshDeviceStatus() async {
    deviceLoading = true;
    notifyListeners();
    try {
      final stableId = await DeviceService.getStableDeviceId();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('device_id', stableId);

      await ApiClient.refreshDeviceStatus();
      deviceCanAccess = await ApiClient.canAccessMobileFeatures();
      deviceMessage = await ApiClient.deviceStatusMessage();
      _lastDeviceRefreshAt = DateTime.now();
    } finally {
      deviceLoading = false;
      notifyListeners();
    }
  }

  void applyProfilePayload(Map<String, dynamic> data) {
    final employee = (data['employee'] as Map?)?.cast<String, dynamic>() ?? {};
    final completion =
        (data['completion'] as Map?)?.cast<String, dynamic>() ?? const {};

    userName = [
      (employee['lastName'] ?? '').toString().trim(),
      (employee['firstName'] ?? '').toString().trim(),
    ].where((e) => e.isNotEmpty).join(' ');
    final position = (employee['position'] as Map?)?.cast<String, dynamic>();
    userPosition = position?['name']?.toString() ?? '';
    userPositionIsDriver = position?['isDriver'] == true;
    userPhone = (employee['phone'] ?? '').toString();
    profileImageUrl = employee['photo']?.toString();
    anketPercent = (completion['percent'] as num?)?.toInt() ?? 0;
    canUseAttendance = completion['canUseAttendance'] == true;

    final serverBank = (employee['bankName'] ?? '').toString().trim();
    bankName = PayrollBanks.resolve(serverBank).name;
    final serverAccount = (employee['bankAccountNumber'] ?? '').toString().trim();
    bankAccountNumber = serverAccount.isEmpty ? null : serverAccount;

    if (BankAccountValidator.isValid(serverAccount)) {
      _localBankAccountNumber = serverAccount;
    }

    _lastProfileRefreshAt = DateTime.now();
    notifyListeners();
    _persistPreview(employee);
  }

  Future<void> _persistPreview(Map<String, dynamic> employee) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', userName);
    await prefs.setString('user_phone', userPhone);
    await prefs.setString(_bankNameKey, bankName);
    if (BankAccountValidator.isValid(_localBankAccountNumber)) {
      await prefs.setString(_bankAccountKey, _localBankAccountNumber!);
    }
  }
}

final mobileSessionStore = MobileSessionStore();
