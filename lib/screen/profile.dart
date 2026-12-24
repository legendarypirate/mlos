import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../color/color.dart';
import '../constants/mongolian_register_alphabet.dart';
import '../constants/payroll_banks.dart';
import '../services/api_client.dart';
import '../services/mobile_session_store.dart';
import '../utils/bank_account_validator.dart';
import '../widgets/mongolian_register_field.dart';
import '../theme/theme_provider.dart';
import '../widgets/notification_bell_button.dart';
import '../widgets/payroll_bank_badge.dart';
import '../widgets/theme_mode_switch.dart';

const _familyRelationOptions = ['spouse', 'child', 'parent', 'sibling', 'other'];
const _emergencyRelationOptions = [
  'spouse',
  'child',
  'parent',
  'sibling',
  'friend',
  'other',
];

const _relationLabels = {
  'spouse': 'Эхнэр/Нөхөр',
  'child': 'Хүүхэд',
  'parent': 'Эцэг эх',
  'sibling': 'Ах дүү',
  'friend': 'Найз',
  'other': 'Бусад',
};

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _bankAccountController = TextEditingController();

  PayrollBankOption _selectedBank = PayrollBanks.defaultOption;
  MongolianRegisterNumber _registerNumber = MongolianRegisterNumber();
  String? _registerValidationMessage;

  bool _loading = true;
  bool _saving = false;
  bool _uploadingPhoto = false;
  bool _editing = false;
  String _gender = '';
  DateTime? _birthDate;
  String? _profileImage;
  Map<String, dynamic> _profile = const {};

  Map<String, dynamic> get _employee =>
      (_profile['employee'] as Map?)?.cast<String, dynamic>() ?? const {};
  List<dynamic> get _schools => (_profile['schools'] as List?) ?? const [];
  List<dynamic> get _awards => (_profile['awards'] as List?) ?? const [];
  List<dynamic> get _families => (_profile['families'] as List?) ?? const [];
  List<dynamic> get _emergencyContacts =>
      (_profile['emergencyContacts'] as List?) ?? const [];
  Map<String, dynamic> get _completion =>
      (_profile['completion'] as Map?)?.cast<String, dynamic>() ?? const {};

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _bankAccountController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final response = await ApiClient.get('/api/v1/profile/mobile/me');
      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded is Map<String, dynamic>
              ? decoded['message']?.toString() ?? 'Профайл ачаалж чадсангүй'
              : 'Профайл ачаалж чадсангүй',
        );
      }
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Хариу буруу байна');
      }
      final data = unwrapApiPayload(decoded);
      _applyProfile(data);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Алдаа: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyProfile(Map<String, dynamic> data) {
    final employee = (data['employee'] as Map?)?.cast<String, dynamic>() ?? {};
    _profile = data;
    _profileImage = employee['photo']?.toString();
    _firstNameController.text = (employee['firstName'] ?? '').toString();
    _lastNameController.text = (employee['lastName'] ?? '').toString();
    _registerNumber = MongolianRegisterNumber.parse(
      employee['registerNo']?.toString(),
    );
    _emailController.text = (employee['email'] ?? '').toString();
    _phoneController.text = (employee['phone'] ?? '').toString();
    _addressController.text = (employee['address'] ?? '').toString();
    final account = (employee['bankAccountNumber'] ?? '').toString().trim();
    _bankAccountController.text =
        account.isNotEmpty
            ? account
            : (mobileSessionStore.effectiveBankAccountNumber ?? '');
    _selectedBank = PayrollBanks.resolve(employee['bankName']?.toString());
    _gender = (employee['gender'] ?? '').toString();
    _birthDate =
        employee['birthDate'] == null
            ? null
            : DateTime.tryParse(employee['birthDate'].toString());
    mobileSessionStore.applyProfilePayload(data);
    _persistPreview(employee);
    if (mounted) setState(() {});
  }

  Future<void> _persistPreview(Map<String, dynamic> employee) async {
    final prefs = await SharedPreferences.getInstance();
    final fullName = [
      (employee['lastName'] ?? '').toString().trim(),
      (employee['firstName'] ?? '').toString().trim(),
    ].where((e) => e.isNotEmpty).join(' ');
    await prefs.setString('user_name', fullName);
    await prefs.setString('user_phone', (employee['phone'] ?? '').toString());
  }

  Future<void> _saveProfile() async {
    final registerMessage = _validateRegisterNumber(_registerNumber);
    if (registerMessage != null) {
      setState(() => _registerValidationMessage = registerMessage);
      return;
    }
    setState(() => _registerValidationMessage = null);

    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final bankAccount = _bankAccountController.text.trim();
      await mobileSessionStore.setLocalBankAccount(
        accountNumber: bankAccount,
        bank: _selectedBank.name,
      );

      final response = await ApiClient.patch(
        '/api/v1/profile/mobile/me',
        body: {
          'firstName': _firstNameController.text.trim(),
          'lastName': _lastNameController.text.trim(),
          'registerNo': _registerNumber.toValue(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'gender': _gender.isEmpty ? null : _gender,
          'birthDate': _birthDate?.toIso8601String(),
          'bankName': _selectedBank.name,
          'bankAccountNumber': bankAccount.isEmpty ? null : bankAccount,
        },
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded is Map<String, dynamic>
              ? decoded['message']?.toString() ?? 'Хадгалахад алдаа гарлаа'
              : 'Хадгалахад алдаа гарлаа',
        );
      }
      if (decoded is! Map<String, dynamic>)
        throw Exception('Хариу буруу байна');
      _applyProfile(unwrapApiPayload(decoded));
      if (!mounted) return;
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Хадгалагдлаа'),
          backgroundColor: AppTheme.snackSuccess,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Алдаа: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _uploadAvatar() async {
    if (_uploadingPhoto) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked == null) return;

    setState(() => _uploadingPhoto = true);
    try {
      final signatureResponse = await ApiClient.post(
        '/api/v1/uploads/image-signature',
        body: {'folder': 'employee'},
      );
      final signatureDecoded = jsonDecode(signatureResponse.body);
      if (signatureResponse.statusCode < 200 ||
          signatureResponse.statusCode >= 300) {
        throw Exception(
          signatureDecoded is Map<String, dynamic>
              ? signatureDecoded['message']?.toString() ??
                  'Зураг байршуулах боломжгүй байна'
              : 'Зураг байршуулах боломжгүй байна',
        );
      }
      if (signatureDecoded is! Map<String, dynamic>) {
        throw Exception('Upload signature буруу байна');
      }
      final sig = unwrapApiPayload(signatureDecoded);

      final uploadRequest = http.MultipartRequest(
        'POST',
        Uri.parse(
          'https://api.cloudinary.com/v1_1/${sig['cloudName']}/image/upload',
        ),
      );
      uploadRequest.fields['api_key'] = sig['apiKey'].toString();
      uploadRequest.fields['timestamp'] = sig['timestamp'].toString();
      uploadRequest.fields['signature'] = sig['signature'].toString();
      uploadRequest.fields['folder'] = sig['folder'].toString();
      uploadRequest.files.add(
        await http.MultipartFile.fromPath('file', picked.path),
      );

      final uploadResponse = await uploadRequest.send();
      final uploadBody = await uploadResponse.stream.bytesToString();
      final uploadJson = jsonDecode(uploadBody) as Map<String, dynamic>;
      if (uploadResponse.statusCode < 200 ||
          uploadResponse.statusCode >= 300 ||
          uploadJson['secure_url'] == null) {
        throw Exception(
          (uploadJson['error'] as Map?)?['message']?.toString() ??
              'Зураг байршуулахад алдаа гарлаа',
        );
      }

      final response = await ApiClient.patch(
        '/api/v1/profile/mobile/me',
        body: {'photo': uploadJson['secure_url'].toString()},
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded is Map<String, dynamic>
              ? decoded['message']?.toString() ?? 'Зураг хадгалж чадсангүй'
              : 'Зураг хадгалж чадсангүй',
        );
      }
      if (decoded is! Map<String, dynamic>)
        throw Exception('Хариу буруу байна');
      _applyProfile(unwrapApiPayload(decoded));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Профайл зураг шинэчлэгдлээ'),
          backgroundColor: AppTheme.snackSuccess,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Алдаа: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _postSection(String path, Map<String, dynamic> body) async {
    await _saveSection(createPath: path, body: body);
  }

  Future<void> _saveSection({
    required String createPath,
    String? updatePath,
    required Map<String, dynamic> body,
  }) async {
    final response =
        updatePath != null
            ? await ApiClient.patch(updatePath, body: body)
            : await ApiClient.post(createPath, body: body);
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map<String, dynamic>
            ? decoded['message']?.toString() ?? 'Хадгалахад алдаа гарлаа'
            : 'Хадгалахад алдаа гарлаа',
      );
    }
    if (decoded is! Map<String, dynamic>) throw Exception('Хариу буруу байна');
    _applyProfile(unwrapApiPayload(decoded));
    mobileSessionStore.refreshProfile(force: true);
  }

  Future<void> _deleteSection(String path) async {
    final response = await ApiClient.delete(path);
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map<String, dynamic>
            ? decoded['message']?.toString() ?? 'Устгахад алдаа гарлаа'
            : 'Устгахад алдаа гарлаа',
      );
    }
    if (decoded is! Map<String, dynamic>) throw Exception('Хариу буруу байна');
    _applyProfile(unwrapApiPayload(decoded));
    mobileSessionStore.refreshProfile(force: true);
  }

  Future<void> _pickBirthDate() async {
    final initial = _birthDate ?? DateTime(1995, 1, 1);
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1950, 1, 1),
      lastDate: DateTime.now(),
      initialDate: initial,
    );
    if (picked != null && mounted) {
      setState(() => _birthDate = picked);
    }
  }

  String _formatDate(dynamic raw, {String empty = '—'}) {
    if (raw == null) return empty;
    final parsed = raw is DateTime ? raw : DateTime.tryParse(raw.toString());
    if (parsed == null) return empty;
    return DateFormat('yyyy-MM-dd').format(parsed.toLocal());
  }

  String _labelForMissing(String key) {
    switch (key) {
      case 'firstName':
        return 'Нэр';
      case 'lastName':
        return 'Овог';
      case 'phone':
        return 'Утас';
      case 'email':
        return 'И-мэйл';
      case 'gender':
        return 'Хүйс';
      case 'birthDate':
        return 'Төрсөн огноо';
      case 'address':
        return 'Хаяг';
      case 'registerNo':
        return 'Регистр';
      case 'schools':
        return 'Боловсрол';
      case 'awards':
        return 'Гавъяа шагнал';
      case 'families':
        return 'Гэр бүлийн байдал';
      case 'emergencyContacts':
        return 'Яаралтай үед холбоо барих';
      default:
        return key;
    }
  }

  String _fullName() {
    return [
      _employee['lastName']?.toString().trim() ?? '',
      _employee['firstName']?.toString().trim() ?? '',
    ].where((e) => e.isNotEmpty).join(' ');
  }

  Future<void> _showSchoolSheet({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final id = existing?['id']?.toString();
    final years = (existing?['years'] as Map?)?.cast<String, dynamic>();
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: existing?['name']?.toString() ?? '');
    final profession = TextEditingController(
      text: existing?['profession']?.toString() ?? '',
    );
    final degree = TextEditingController(text: existing?['degree']?.toString() ?? '');
    final from = TextEditingController(text: years?['from']?.toString() ?? '');
    final to = TextEditingController(text: years?['to']?.toString() ?? '');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      builder:
          (ctx) => _sheetWrapper(
            title: isEdit ? 'Боловсрол засах' : 'Боловсрол нэмэх',
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  _sheetInput('Сургуулийн нэр', name, required: true),
                  const SizedBox(height: 12),
                  _sheetInput('Мэргэжил', profession),
                  const SizedBox(height: 12),
                  _sheetInput('Зэрэг', degree),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _sheetInput(
                          'Элссэн он',
                          from,
                          keyboard: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _sheetInput(
                          'Төгссөн он',
                          to,
                          keyboard: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _sheetSubmit(() async {
                    if (!formKey.currentState!.validate()) return;
                    await _saveSection(
                      createPath: '/api/v1/profile/mobile/me/schools',
                      updatePath:
                          isEdit ? '/api/v1/profile/mobile/me/schools/$id' : null,
                      body: {
                        'name': name.text.trim(),
                        'profession': profession.text.trim(),
                        'degree': degree.text.trim(),
                        'years': {
                          if (from.text.trim().isNotEmpty)
                            'from': int.tryParse(from.text.trim()),
                          if (to.text.trim().isNotEmpty)
                            'to': int.tryParse(to.text.trim()),
                        },
                      },
                    );
                    if (mounted) Navigator.pop(ctx);
                  }),
                  if (isEdit) ...[
                    const SizedBox(height: 8),
                    _sheetDelete(() async {
                      await _deleteSection('/api/v1/profile/mobile/me/schools/$id');
                      if (mounted) Navigator.pop(ctx);
                    }),
                  ],
                ],
              ),
            ),
          ),
    );
  }

  Future<void> _showAwardSheet({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final id = existing?['id']?.toString();
    final formKey = GlobalKey<FormState>();
    final type = TextEditingController(text: existing?['type']?.toString() ?? '');
    final notes = TextEditingController(text: existing?['notes']?.toString() ?? '');
    DateTime? awardedAt =
        existing?['awardedAt'] != null
            ? DateTime.tryParse(existing!['awardedAt'].toString())
            : DateTime.now();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => _sheetWrapper(
                  title: isEdit ? 'Гавъяа шагнал засах' : 'Гавъяа шагнал нэмэх',
                  child: Form(
                    key: formKey,
                    child: Column(
                      children: [
                        _sheetInput('Шагналын төрөл', type, required: true),
                        const SizedBox(height: 12),
                        _dateTile(
                          'Огноо',
                          awardedAt == null ? 'Сонгох' : _formatDate(awardedAt),
                          () async {
                            final picked = await showDatePicker(
                              context: context,
                              firstDate: DateTime(2000, 1, 1),
                              lastDate: DateTime.now(),
                              initialDate: awardedAt ?? DateTime.now(),
                            );
                            if (picked != null) {
                              setModalState(() => awardedAt = picked);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        _sheetInput('Тайлбар', notes, maxLines: 3),
                        const SizedBox(height: 16),
                        _sheetSubmit(() async {
                          if (!formKey.currentState!.validate() ||
                              awardedAt == null) {
                            return;
                          }
                          await _saveSection(
                            createPath: '/api/v1/profile/mobile/me/awards',
                            updatePath:
                                isEdit ? '/api/v1/profile/mobile/me/awards/$id' : null,
                            body: {
                              'type': type.text.trim(),
                              'awardedAt': awardedAt!.toIso8601String(),
                              'notes': notes.text.trim(),
                            },
                          );
                          if (mounted) Navigator.pop(ctx);
                        }),
                        if (isEdit) ...[
                          const SizedBox(height: 8),
                          _sheetDelete(() async {
                            await _deleteSection('/api/v1/profile/mobile/me/awards/$id');
                            if (mounted) Navigator.pop(ctx);
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
          ),
    );
  }

  Future<void> _showFamilySheet({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final id = existing?['id']?.toString();
    final formKey = GlobalKey<FormState>();
    final fullName = TextEditingController(
      text: existing?['fullName']?.toString() ?? '',
    );
    final phone = TextEditingController(text: existing?['phone']?.toString() ?? '');
    final work = TextEditingController(text: existing?['work']?.toString() ?? '');
    String relationType =
        _familyRelationOptions.contains(existing?['relationType']?.toString())
            ? existing!['relationType'].toString()
            : _familyRelationOptions.first;
    DateTime? birthDate =
        existing?['birthDate'] != null
            ? DateTime.tryParse(existing!['birthDate'].toString())
            : null;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => _sheetWrapper(
                  title: isEdit ? 'Гэр бүлийн хүн засах' : 'Гэр бүлийн хүн нэмэх',
                  child: Form(
                    key: formKey,
                    child: Column(
                      children: [
                        _sheetInput('Овог нэр', fullName, required: true),
                        const SizedBox(height: 12),
                        _sheetInput(
                          'Утас',
                          phone,
                          keyboard: TextInputType.phone,
                        ),
                        const SizedBox(height: 12),
                        _sheetInput('Ажил', work),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: relationType,
                          decoration: AppTheme.inputDecoration(
                            hint: 'Хамаарал',
                          ),
                          items:
                              _familyRelationOptions
                                  .map(
                                    (item) => DropdownMenuItem(
                                      value: item,
                                      child: Text(_relationLabels[item] ?? item),
                                    ),
                                  )
                                  .toList(),
                          onChanged:
                              (v) => setModalState(() {
                                relationType = v ?? _familyRelationOptions.first;
                                if (relationType != 'child') {
                                  birthDate = null;
                                }
                              }),
                        ),
                        if (relationType == 'child') ...[
                          const SizedBox(height: 12),
                          _dateTile(
                            'Төрсөн огноо',
                            birthDate == null ? 'Сонгох' : _formatDate(birthDate),
                            () async {
                              final picked = await showDatePicker(
                                context: context,
                                firstDate: DateTime(1950, 1, 1),
                                lastDate: DateTime.now(),
                                initialDate: birthDate ?? DateTime(2015, 1, 1),
                              );
                              if (picked != null) {
                                setModalState(() => birthDate = picked);
                              }
                            },
                          ),
                        ],
                        const SizedBox(height: 16),
                        _sheetSubmit(() async {
                          if (!formKey.currentState!.validate()) return;
                          if (relationType == 'child' && birthDate == null) {
                            throw Exception('Хүүхдийн төрсөн огноо сонгоно уу');
                          }
                          final body = <String, dynamic>{
                            'fullName': fullName.text.trim(),
                            'phone': phone.text.trim(),
                            'work': work.text.trim(),
                            'relationType': relationType,
                          };
                          if (relationType == 'child' && birthDate != null) {
                            body['birthDate'] = _formatDate(birthDate);
                          }
                          await _saveSection(
                            createPath: '/api/v1/profile/mobile/me/families',
                            updatePath:
                                isEdit ? '/api/v1/profile/mobile/me/families/$id' : null,
                            body: body,
                          );
                          if (mounted) Navigator.pop(ctx);
                        }),
                        if (isEdit) ...[
                          const SizedBox(height: 8),
                          _sheetDelete(() async {
                            await _deleteSection('/api/v1/profile/mobile/me/families/$id');
                            if (mounted) Navigator.pop(ctx);
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
          ),
    );
  }

  Future<void> _showEmergencySheet({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final id = existing?['id']?.toString();
    final formKey = GlobalKey<FormState>();
    final fullName = TextEditingController(
      text: existing?['fullName']?.toString() ?? '',
    );
    final phone = TextEditingController(text: existing?['phone']?.toString() ?? '');
    final address = TextEditingController(text: existing?['address']?.toString() ?? '');
    String relationType =
        _emergencyRelationOptions.contains(existing?['relationType']?.toString())
            ? existing!['relationType'].toString()
            : _emergencyRelationOptions.first;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (ctx, setModalState) => _sheetWrapper(
                  title:
                      isEdit ? 'Яаралтай холбоо засах' : 'Яаралтай холбоо нэмэх',
                  child: Form(
                    key: formKey,
                    child: Column(
                      children: [
                        _sheetInput('Овог нэр', fullName, required: true),
                        const SizedBox(height: 12),
                        _sheetInput(
                          'Утас',
                          phone,
                          keyboard: TextInputType.phone,
                          required: true,
                        ),
                        const SizedBox(height: 12),
                        _sheetInput('Хаяг', address, maxLines: 2),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: relationType,
                          decoration: AppTheme.inputDecoration(
                            hint: 'Хамаарал',
                          ),
                          items:
                              _emergencyRelationOptions
                                  .map(
                                    (item) => DropdownMenuItem(
                                      value: item,
                                      child: Text(_relationLabels[item] ?? item),
                                    ),
                                  )
                                  .toList(),
                          onChanged:
                              (v) => setModalState(
                                () =>
                                    relationType = v ?? _emergencyRelationOptions.first,
                              ),
                        ),
                        const SizedBox(height: 16),
                        _sheetSubmit(() async {
                          if (!formKey.currentState!.validate()) return;
                          await _saveSection(
                            createPath: '/api/v1/profile/mobile/me/emergency-contacts',
                            updatePath:
                                isEdit
                                    ? '/api/v1/profile/mobile/me/emergency-contacts/$id'
                                    : null,
                            body: {
                              'fullName': fullName.text.trim(),
                              'phone': phone.text.trim(),
                              'address': address.text.trim(),
                              'relationType': relationType,
                            },
                          );
                          if (mounted) Navigator.pop(ctx);
                        }),
                        if (isEdit) ...[
                          const SizedBox(height: 8),
                          _sheetDelete(() async {
                            await _deleteSection(
                              '/api/v1/profile/mobile/me/emergency-contacts/$id',
                            );
                            if (mounted) Navigator.pop(ctx);
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_completion['percent'] as num?)?.toInt() ?? 0;
    final position = (_employee['position'] as Map?)?['name']?.toString() ?? '';
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.screenBg,
          body: SafeArea(
            child:
                _loading
                    ? Center(
                      child: CircularProgressIndicator(color: AppTheme.neon),
                    )
                    : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildProfileTopBar(),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: _buildProfileHeader(position),
                            ),
                            const SizedBox(height: 24),
                            _buildCompletionCard(percent),
                            const SizedBox(height: 16),
                            _buildInfoCard(),
                            const SizedBox(height: 16),
                            _buildSectionCard(
                              title: 'Боловсрол',
                              icon: Icons.school_outlined,
                              action: () => _showSchoolSheet(),
                              child:
                                  _schools.isEmpty
                                      ? _emptyText('Боловсролын мэдээлэл алга')
                                      : Column(
                                        children:
                                            _schools
                                                .map(
                                                  (item) => _listTile(
                                                    title:
                                                        item['name']?.toString() ??
                                                        '—',
                                                    subtitle:
                                                        '${item['profession'] ?? ''} ${item['degree'] ?? ''}'
                                                            .trim(),
                                                    trailing: _schoolYearsLabel(
                                                      item['years'] as Map?,
                                                    ),
                                                    onEdit:
                                                        () => _showSchoolSheet(
                                                          existing:
                                                              Map<String, dynamic>.from(
                                                                item as Map,
                                                              ),
                                                        ),
                                                  ),
                                                )
                                                .toList(),
                                      ),
                            ),
                            const SizedBox(height: 16),
                            _buildSectionCard(
                              title: 'Гавъяа шагнал',
                              icon: Icons.workspace_premium_outlined,
                              action: () => _showAwardSheet(),
                              child:
                                  _awards.isEmpty
                                      ? _emptyText('Шагналын мэдээлэл алга')
                                      : Column(
                                        children:
                                            _awards
                                                .map(
                                                  (item) => _listTile(
                                                    title:
                                                        item['type']?.toString() ??
                                                        '—',
                                                    subtitle:
                                                        item['notes']?.toString() ??
                                                        '',
                                                    trailing: _formatDate(
                                                      item['awardedAt'],
                                                    ),
                                                    onEdit:
                                                        () => _showAwardSheet(
                                                          existing:
                                                              Map<String, dynamic>.from(
                                                                item as Map,
                                                              ),
                                                        ),
                                                  ),
                                                )
                                                .toList(),
                                      ),
                            ),
                            const SizedBox(height: 16),
                            _buildSectionCard(
                              title: 'Гэр бүлийн байдал',
                              icon: Icons.family_restroom_outlined,
                              action: () => _showFamilySheet(),
                              child:
                                  _families.isEmpty
                                      ? _emptyText('Гэр бүлийн мэдээлэл алга')
                                      : Column(
                                        children:
                                            _families
                                                .map(
                                                  (item) => _listTile(
                                                    title:
                                                        item['fullName']
                                                            ?.toString() ??
                                                        '—',
                                                    subtitle: _familySubtitle(item),
                                                    trailing:
                                                        item['work']?.toString() ??
                                                        '',
                                                    onEdit:
                                                        () => _showFamilySheet(
                                                          existing:
                                                              Map<String, dynamic>.from(
                                                                item as Map,
                                                              ),
                                                        ),
                                                  ),
                                                )
                                                .toList(),
                                      ),
                            ),
                            const SizedBox(height: 16),
                            _buildSectionCard(
                              title: 'Яаралтай үед холбоо барих',
                              icon: Icons.contact_phone_outlined,
                              action: () => _showEmergencySheet(),
                              child:
                                  _emergencyContacts.isEmpty
                                      ? _emptyText('Яаралтай холбоо алга')
                                      : Column(
                                        children:
                                            _emergencyContacts
                                                .map(
                                                  (item) => _listTile(
                                                    title:
                                                        item['fullName']
                                                            ?.toString() ??
                                                        '—',
                                                    subtitle:
                                                        '${_familyRelation(item['relationType'])} · ${item['phone'] ?? '—'}',
                                                    trailing:
                                                        item['address']
                                                            ?.toString() ??
                                                        '',
                                                    onEdit:
                                                        () => _showEmergencySheet(
                                                          existing:
                                                              Map<String, dynamic>.from(
                                                                item as Map,
                                                              ),
                                                        ),
                                                  ),
                                                )
                                                .toList(),
                                      ),
                            ),
                            if (_editing) ...[
                              const SizedBox(height: 20),
                              SizedBox(
                                height: 44,
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _saving ? null : _saveProfile,
                                  style: AppTheme.primaryButtonStyle,
                                  child:
                                      _saving
                                          ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppTheme.darkBg,
                                            ),
                                          )
                                          : Text(
                                            'ХАДГАЛАХ',
                                            style: GoogleFonts.onest(
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1.5,
                                              color: AppTheme.darkBg,
                                            ),
                                          ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
          ),
        );
      },
    );
  }

  Widget _buildProfileTopBar() {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: IconButton(
              onPressed: () => Navigator.pop(context, false),
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppTheme.darkText,
                size: 18,
              ),
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Хувийн мэдээлэл',
              style: GoogleFonts.onest(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkText,
              ),
            ),
          ),
          const ThemeModeAppBarSwitch(),
          const SizedBox(width: 8),
          const NotificationBellButton(size: 20),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(String position) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _fullName().isNotEmpty ? _fullName() : 'Хэрэглэгч',
                style: GoogleFonts.onest(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                position.isNotEmpty ? position : 'Хэрэглэгч',
                style: GoogleFonts.onest(
                  fontSize: 14,
                  color: AppTheme.mutedText,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        _buildAvatar((_completion['percent'] as num?)?.toInt() ?? 0),
      ],
    );
  }

  Widget _buildAvatar(int percent) {
    final safePercent = percent.clamp(0, 100);
    final ringColor = safePercent > 90 ? AppTheme.neon : Colors.orange;
    return SizedBox(
      width: 116,
      height: 116,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 103,
            height: 103,
            child: CircularProgressIndicator(
              value: safePercent / 100,
              strokeWidth: 7,
              backgroundColor: AppTheme.borderColor,
              valueColor: AlwaysStoppedAnimation<Color>(ringColor),
            ),
          ),
          Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.cardBg, width: 3),
            ),
            child: ClipOval(
              child:
                  _profileImage != null && _profileImage!.isNotEmpty
                      ? Image.network(
                        _profileImage!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _avatarPlaceholder(),
                      )
                      : _avatarPlaceholder(),
            ),
          ),
          Positioned(
            bottom: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: ringColor.withValues(alpha: 0.4)),
              ),
              child: Text(
                '$safePercent%',
                style: GoogleFonts.onest(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: ringColor,
                ),
              ),
            ),
          ),
          Positioned(
            right: 2,
            top: 2,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _uploadingPhoto ? null : _uploadAvatar,
                borderRadius: BorderRadius.circular(999),
                child: Ink(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.neon, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Center(
                    child:
                        _uploadingPhoto
                            ? SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.onNeon,
                              ),
                            )
                            : Icon(Icons.edit, color: AppTheme.neon, size: 16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarPlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppTheme.lightTeal,
      child: Icon(
        Icons.person_outline,
        color: AppTheme.primaryTeal,
        size: 40,
      ),
    );
  }

  Widget _buildCompletionCard(int percent) {
    final missing = (_completion['missing'] as List?) ?? const [];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: percent > 90 ? AppTheme.neon : Colors.orange,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              percent > 90
                  ? 'Ирц бүртгэхэд бэлэн'
                  : '90%-аас дээш бөглөөд ирцээ нээнэ',
              style: GoogleFonts.onest(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkText,
              ),
            ),
          ),
          if (missing.isNotEmpty)
            Flexible(
              child: Text(
                missing
                    .take(2)
                    .map((e) => _labelForMissing(e.toString()))
                    .join(' · '),
                textAlign: TextAlign.right,
                style: GoogleFonts.onest(
                  fontSize: 12.5,
                  color: AppTheme.mutedText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Хувийн мэдээлэл', style: AppTheme.cardTitle),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                splashRadius: 18,
                icon: Icon(
                  _editing ? Icons.close : Icons.edit,
                  color: AppTheme.darkText,
                  size: 20,
                ),
                onPressed: () => setState(() => _editing = !_editing),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _editableField('Овог', _lastNameController, enabled: _editing),
          const SizedBox(height: 14),
          _editableField('Нэр', _firstNameController, enabled: _editing),
          const SizedBox(height: 14),
          _registerField(),
          const SizedBox(height: 14),
          _editableField(
            'И-мэйл',
            _emailController,
            enabled: _editing,
            keyboard: TextInputType.emailAddress,
          ),
          const SizedBox(height: 14),
          _editableField(
            'Утас',
            _phoneController,
            enabled: _editing,
            keyboard: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          _genderField(),
          const SizedBox(height: 14),
          _birthDateField(),
          const SizedBox(height: 14),
          _editableField(
            'Оршин суугаа хаяг',
            _addressController,
            enabled: _editing,
            maxLines: 3,
          ),
          const SizedBox(height: 14),
          _bankAccountField(),
        ],
      ),
    );
  }

  String? _validateRegisterNumber(MongolianRegisterNumber value) {
    if (value.letter1 == null || value.letter2 == null) {
      return 'Регистрийн эхний 2 үсгийг сонгоно уу';
    }
    if (!RegExp(r'^\d{8}$').hasMatch(value.digits)) {
      return 'Регистрийн үлдсэн 8 оронтой тоог оруулна уу';
    }
    return null;
  }

  Widget _registerField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MongolianRegisterField(
          enabled: _editing,
          value: _registerNumber,
          onChanged: (next) {
            setState(() {
              _registerNumber = next;
              _registerValidationMessage = null;
            });
          },
        ),
        if (_registerValidationMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _registerValidationMessage!,
            style: GoogleFonts.onest(
              fontSize: 12,
              color: Colors.red.shade400,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _bankPickerTile(PayrollBankOption bank) {
    final selected = bank.name == _selectedBank.name;
    return InkWell(
      onTap: () => setState(() => _selectedBank = bank),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 68,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? bank.brandColor : AppTheme.borderColor,
            width: selected ? 2 : 1,
          ),
          boxShadow:
              selected
                  ? [
                    BoxShadow(
                      color: bank.brandColor.withValues(alpha: 0.18),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                  : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PayrollBankBadge(bank: bank, size: 36),
            const SizedBox(height: 6),
            Text(
              bank.shortLabel,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.onest(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? bank.brandColor : AppTheme.darkText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bankAccountField() {
    final accentColor = _selectedBank.brandColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.isDark ? const Color(0xFF1C1C20) : const Color(0xFFFAFAF8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.isDark
              ? const Color(0xFF3A3A40)
              : const Color(0xFFE6E2DA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PayrollBankBadge(bank: _selectedBank, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedBank.name,
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Цалингийн данс',
                      style: GoogleFonts.onest(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_editing) ...[
            const SizedBox(height: 12),
            Text('Банк сонгох', style: AppTheme.labelStyle),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  PayrollBanks.options.map(_bankPickerTile).toList(growable: false),
            ),
          ],
          const SizedBox(height: 12),
          if (_editing)
            TextFormField(
              controller: _bankAccountController,
              keyboardType: TextInputType.number,
              maxLength: BankAccountValidator.accountLength,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: GoogleFonts.onest(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
                color: AppTheme.darkText,
              ),
              decoration: AppTheme.inputDecoration(
                hint: '0000 000 000',
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  child: Icon(
                    Icons.credit_card_rounded,
                    color: accentColor.withValues(alpha: 0.9),
                    size: 20,
                  ),
                ),
              ).copyWith(
                counterText: '',
                filled: true,
                fillColor: AppTheme.cardBg,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: accentColor.withValues(alpha: 0.75),
                    width: 1.5,
                  ),
                ),
              ),
              validator: (value) {
                final raw = (value ?? '').trim();
                if (raw.isEmpty) return 'Дансны дугаар оруулна уу';
                if (!BankAccountValidator.isValid(raw)) {
                  return '10 оронтой данс оруулна уу';
                }
                return null;
              },
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Text(
                _bankAccountController.text.isNotEmpty
                    ? formatBankAccountDisplay(_bankAccountController.text)
                    : '—',
                style: GoogleFonts.onest(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: AppTheme.darkText,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Future<void> Function() action,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.neon, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: AppTheme.cardTitle)),
              TextButton.icon(
                onPressed: action,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Нэмэх'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: GoogleFonts.onest(fontSize: 13, color: AppTheme.mutedText),
      ),
    );
  }

  Widget _listTile({
    required String title,
    required String subtitle,
    required String trailing,
    VoidCallback? onEdit,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.screenBg.withValues(alpha: AppTheme.isDark ? 0.4 : 1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkText,
                  ),
                ),
                if (subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GoogleFonts.onest(
                      fontSize: 12.5,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing.trim().isNotEmpty) ...[
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                trailing,
                textAlign: TextAlign.right,
                style: GoogleFonts.onest(
                  fontSize: 12.5,
                  color: AppTheme.mutedText,
                ),
              ),
            ),
          ],
          if (onEdit != null) ...[
            const SizedBox(width: 4),
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 18),
              color: AppTheme.neon,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              tooltip: 'Засах',
            ),
          ],
        ],
      ),
    );
  }

  Widget _editableField(
    String label,
    TextEditingController controller, {
    required bool enabled,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTheme.labelStyle),
        const SizedBox(height: 8),
        if (enabled)
          TextFormField(
            controller: controller,
            keyboardType: keyboard,
            maxLines: maxLines,
            style: GoogleFonts.onest(fontSize: 15, color: AppTheme.darkText),
            decoration: AppTheme.inputDecoration(hint: label),
            validator: (v) {
              if ((label == 'Овог' || label == 'Нэр' || label == 'Утас') &&
                  (v == null || v.trim().isEmpty)) {
                return '$label оруулна уу';
              }
              return null;
            },
          )
        else
          Text(
            controller.text.isNotEmpty ? controller.text : '—',
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.darkText,
            ),
          ),
      ],
    );
  }

  Widget _genderField() {
    const options = ['male', 'female'];
    const labels = {'male': 'Эрэгтэй', 'female': 'Эмэгтэй'};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Хүйс', style: AppTheme.labelStyle),
        const SizedBox(height: 8),
        if (_editing)
          DropdownButtonFormField<String>(
            initialValue: options.contains(_gender) ? _gender : null,
            decoration: AppTheme.inputDecoration(hint: 'Сонгох'),
            items:
                options
                    .map(
                      (g) => DropdownMenuItem(
                        value: g,
                        child: Text(labels[g] ?? g),
                      ),
                    )
                    .toList(),
            onChanged: (v) => setState(() => _gender = v ?? ''),
          )
        else
          Text(
            labels[_gender] ?? (_gender.isNotEmpty ? _gender : '—'),
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.darkText,
            ),
          ),
      ],
    );
  }

  Widget _birthDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Төрсөн огноо', style: AppTheme.labelStyle),
        const SizedBox(height: 8),
        if (_editing)
          InkWell(
            onTap: _pickBirthDate,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: AppTheme.inputDecoration(hint: 'Төрсөн огноо сонгох'),
              child: Text(
                _birthDate == null ? 'Сонгох' : _formatDate(_birthDate),
                style: GoogleFonts.onest(
                  fontSize: 15,
                  color: AppTheme.darkText,
                ),
              ),
            ),
          )
        else
          Text(
            _formatDate(_birthDate),
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.darkText,
            ),
          ),
      ],
    );
  }

  Widget _sheetWrapper({required String title, required Widget child}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTheme.cardTitle),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _sheetInput(
    String hint,
    TextEditingController controller, {
    bool required = false,
    int maxLines = 1,
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      style: GoogleFonts.onest(fontSize: 15, color: AppTheme.darkText),
      decoration: AppTheme.inputDecoration(hint: hint),
      validator:
          required
              ? (v) => v == null || v.trim().isEmpty ? '$hint оруулна уу' : null
              : null,
    );
  }

  Widget _sheetSubmit(Future<void> Function() onPressed) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: AppTheme.primaryButtonStyle,
        onPressed: () async {
          try {
            await onPressed();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Хадгалагдлаа'),
                backgroundColor: AppTheme.snackSuccess,
              ),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Алдаа: $e'), backgroundColor: Colors.red),
            );
          }
        },
        child: const Text('Хадгалах'),
      ),
    );
  }

  Widget _sheetDelete(Future<void> Function() onPressed) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red.shade400,
          side: BorderSide(color: Colors.red.shade300),
        ),
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder:
                (ctx) => AlertDialog(
                  title: const Text('Устгах уу?'),
                  content: const Text('Энэ мэдээллийг устгахдаа итгэлтэй байна уу?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Болих'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Устгах'),
                    ),
                  ],
                ),
          );
          if (confirmed != true || !mounted) return;
          try {
            await onPressed();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Устгагдлаа'),
                backgroundColor: AppTheme.snackSuccess,
              ),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Алдаа: $e'), backgroundColor: Colors.red),
            );
          }
        },
        child: const Text('Устгах'),
      ),
    );
  }

  Widget _dateTile(String label, String value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: AppTheme.inputDecoration(hint: label),
        child: Text(
          value,
          style: GoogleFonts.onest(fontSize: 15, color: AppTheme.darkText),
        ),
      ),
    );
  }

  String _schoolYearsLabel(Map? years) {
    if (years == null) return '';
    final from = years['from']?.toString() ?? '';
    final to = years['to']?.toString() ?? '';
    if (from.isEmpty && to.isEmpty) return '';
    return '$from - $to'.trim();
  }

  String _familyRelation(dynamic value) {
    return _relationLabels[value?.toString()] ?? '—';
  }

  String _familySubtitle(Map item) {
    final relation = _familyRelation(item['relationType']);
    final phone = item['phone']?.toString() ?? 'утасгүй';
    if (item['relationType']?.toString() == 'child' &&
        item['birthDate'] != null) {
      return '$relation · ${_formatDate(item['birthDate'])} · $phone';
    }
    return '$relation · $phone';
  }
}
