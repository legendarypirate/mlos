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
import '../widgets/confirm_dialog.dart';
import '../widgets/form_fields.dart';
import '../widgets/hero_header.dart';
import '../widgets/list_row.dart';
import '../widgets/main_button.dart';
import '../widgets/notification_bell_button.dart';
import '../widgets/payroll_bank_badge.dart';
import '../widgets/screen_header.dart';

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
      showAppSnack(context, 'Алдаа: $e', error: true);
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
      showAppSnack(context, 'Хадгалагдлаа', ok: true);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, 'Алдаа: $e', error: true);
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
      showAppSnack(context, 'Профайл зураг шинэчлэгдлээ', ok: true);
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, 'Алдаа: $e', error: true);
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
                        LabeledField(
                          label: 'Хамаарал',
                          child: DropdownButtonFormField<String>(
                          value: relationType,
                          style: appInputTextStyle,
                          dropdownColor: AppTheme.card,
                          borderRadius: BorderRadius.circular(14),
                          decoration: appInputDecoration(),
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
                        LabeledField(
                          label: 'Хамаарал',
                          child: DropdownButtonFormField<String>(
                          value: relationType,
                          style: appInputTextStyle,
                          dropdownColor: AppTheme.card,
                          borderRadius: BorderRadius.circular(14),
                          decoration: appInputDecoration(),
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
    AppTheme.watch(context);
    final percent = (_completion['percent'] as num?)?.toInt() ?? 0;
    final position = (_employee['position'] as Map?)?['name']?.toString() ?? '';
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.screenBg,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                ScreenHeader(
                  title: 'Хувийн мэдээлэл',
                  showBack: true,
                  onBack: () => Navigator.pop(context, false),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HeroCircleButton(
                        icon: themeProvider.icon,
                        tooltip: themeProvider.label,
                        onPressed: themeProvider.cycle,
                      ),
                      const SizedBox(width: 10),
                      const NotificationBellButton(onHero: true),
                    ],
                  ),
                ),
                Expanded(
                  child:
                      _loading
                          ? Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.accent,
                            ),
                          )
                          // One scroll view with a Column: every field stays
                          // alive (and keeps its text and validation) while
                          // the page scrolls.
                          : SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildProfileHeader(position),
                                  const SizedBox(height: 20),
                                  _buildCompletionCard(percent),
                                  const SizedBox(height: 28),
                                  _buildInfoCard(),
                                  const SizedBox(height: 28),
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
                                ],
                              ),
                            ),
                          ),
                ),
              ],
            ),
          ),
          // Editing: the one main button, fixed at the bottom.
          bottomNavigationBar:
              _editing && !_loading
                  ? BottomActionBar(
                    child: MainButton(
                      label: 'Хадгалах',
                      loading: _saving,
                      onPressed: _saving ? null : _saveProfile,
                    ),
                  )
                  : null,
        );
      },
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
                  fontSize: 22,
                  height: 28 / 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                position.isNotEmpty ? position : 'Хэрэглэгч',
                style: GoogleFonts.onest(
                  fontSize: 16,
                  color: AppTheme.muted,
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
    // Complete: neutral ok (red never means good); not yet: late (orange).
    final ringColor = safePercent > 90 ? AppTheme.ok : AppTheme.late;
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 106,
            height: 106,
            child: CircularProgressIndicator(
              value: safePercent / 100,
              strokeWidth: 7,
              backgroundColor: AppTheme.line,
              valueColor: AlwaysStoppedAnimation<Color>(ringColor),
            ),
          ),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.card, width: 3),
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
            bottom: -6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: ringColor, width: 1.5),
              ),
              child: Text(
                '$safePercent%',
                style: GoogleFonts.onest(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ringColor,
                ),
              ),
            ),
          ),
          Positioned(
            right: -4,
            top: -4,
            child: Tooltip(
              message: 'Зураг солих',
              child: Material(
                color: AppTheme.card,
                shape: CircleBorder(
                  side: BorderSide(color: AppTheme.accent, width: 2),
                ),
                child: InkWell(
                  onTap: _uploadingPhoto ? null : _uploadAvatar,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child:
                          _uploadingPhoto
                              ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.accent,
                                ),
                              )
                              : Icon(
                                Icons.edit,
                                color: AppTheme.accent,
                                size: 20,
                              ),
                    ),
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
      color: AppTheme.tint,
      child: Icon(
        Icons.person_outline,
        color: AppTheme.accent,
        size: 40,
      ),
    );
  }

  /// The completion percent and its 90% message: a big box, easy to see.
  Widget _buildCompletionCard(int percent) {
    final missing = (_completion['missing'] as List?) ?? const [];
    final ready = percent > 90;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: ready ? AppTheme.segmentBg : AppTheme.warningBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$percent%',
            style: GoogleFonts.onest(
              fontSize: 28,
              height: 34 / 28,
              fontWeight: FontWeight.w800,
              color: ready ? AppTheme.ok : AppTheme.warningText,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      ready
                          ? Icons.check_circle_rounded
                          : Icons.info_outline_rounded,
                      size: 20,
                      color: ready ? AppTheme.ok : AppTheme.warningIcon,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        percent > 90
                            ? 'Ирц бүртгэхэд бэлэн'
                            : '90%-аас дээш бөглөөд ирцээ нээнэ',
                        style: GoogleFonts.onest(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w700,
                          color: ready ? AppTheme.text : AppTheme.warningText,
                        ),
                      ),
                    ),
                  ],
                ),
                if (missing.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    missing
                        .take(2)
                        .map((e) => _labelForMissing(e.toString()))
                        .join(' · '),
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      height: 19 / 14,
                      color: ready ? AppTheme.muted : AppTheme.warningText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: SectionTitle('Хувийн мэдээлэл')),
            IconButton(
              tooltip: _editing ? 'Болих' : 'Засах',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                _editing ? Icons.close : Icons.edit,
                color: _editing ? AppTheme.text : AppTheme.accent,
                size: 22,
              ),
              onPressed: () => setState(() => _editing = !_editing),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _editableField('Овог', _lastNameController, enabled: _editing),
        const SizedBox(height: 16),
        _editableField('Нэр', _firstNameController, enabled: _editing),
        const SizedBox(height: 16),
        _registerField(),
        const SizedBox(height: 16),
        _editableField(
          'И-мэйл',
          _emailController,
          enabled: _editing,
          keyboard: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        _editableField(
          'Утас',
          _phoneController,
          enabled: _editing,
          keyboard: TextInputType.phone,
        ),
        const SizedBox(height: 16),
        _genderField(),
        const SizedBox(height: 16),
        _birthDateField(),
        const SizedBox(height: 16),
        _editableField(
          'Оршин суугаа хаяг',
          _addressController,
          enabled: _editing,
          maxLines: 3,
        ),
        const SizedBox(height: 16),
        _bankAccountField(),
      ],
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
              fontSize: 14,
              color: AppTheme.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _bankPickerTile(PayrollBankOption bank) {
    final selected = bank.name == _selectedBank.name;
    return Semantics(
      selected: selected,
      button: true,
      label: bank.name,
      child: InkWell(
        onTap: () => setState(() => _selectedBank = bank),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 72,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(14),
            // The bank's own colour marks the selected bank (logo colours).
            border: Border.all(
              color: selected ? bank.brandColor : AppTheme.line,
              width: selected ? 2.5 : 1.5,
            ),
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
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: AppTheme.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bankAccountField() {
    final accentColor = _selectedBank.brandColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.segmentBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PayrollBankBadge(bank: _selectedBank, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedBank.name,
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Цалингийн данс',
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_editing) ...[
            const SizedBox(height: 14),
            const FieldLabel('Банк сонгох'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  PayrollBanks.options.map(_bankPickerTile).toList(growable: false),
            ),
          ],
          const SizedBox(height: 14),
          if (_editing)
            TextFormField(
              controller: _bankAccountController,
              keyboardType: TextInputType.number,
              maxLength: BankAccountValidator.accountLength,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: GoogleFonts.onest(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
                color: AppTheme.text,
              ),
              decoration: appInputDecoration(
                hint: '0000 000 000',
                prefixIcon: Icon(
                  Icons.credit_card_rounded,
                  color: accentColor,
                  size: 22,
                ),
              ).copyWith(
                counterText: '',
                filled: true,
                fillColor: AppTheme.card,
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
            Text(
              _bankAccountController.text.isNotEmpty
                  ? formatBankAccountDisplay(_bankAccountController.text)
                  : '—',
              style: GoogleFonts.onest(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                color: AppTheme.text,
                fontFeatures: const [FontFeature.tabularFigures()],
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(child: SectionTitle(title)),
              TextButton.icon(
                onPressed: action,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.accent,
                  minimumSize: const Size(0, 44),
                ),
                icon: const Icon(Icons.add, size: 20),
                label: Text(
                  'Нэмэх',
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          child,
        ],
      ),
    );
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        text,
        style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
      ),
    );
  }

  Widget _listTile({
    required String title,
    required String subtitle,
    required String trailing,
    VoidCallback? onEdit,
  }) {
    return InkWell(
      onTap: onEdit,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppTheme.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.onest(
                      fontSize: 16,
                      height: 22 / 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                    ),
                  ),
                  if (subtitle.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        height: 19 / 14,
                        color: AppTheme.muted,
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
                    fontSize: 14,
                    color: AppTheme.muted,
                  ),
                ),
              ),
            ],
            if (onEdit != null)
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
                color: AppTheme.accent,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Засах',
              ),
          ],
        ),
      ),
    );
  }

  TextStyle get _readValueStyle => GoogleFonts.onest(
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
    color: AppTheme.text,
  );

  Widget _editableField(
    String label,
    TextEditingController controller, {
    required bool enabled,
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return LabeledField(
      label: label,
      child:
          enabled
              ? TextFormField(
                controller: controller,
                keyboardType: keyboard,
                maxLines: maxLines,
                style: appInputTextStyle,
                decoration: appInputDecoration(hint: label),
                validator: (v) {
                  if ((label == 'Овог' || label == 'Нэр' || label == 'Утас') &&
                      (v == null || v.trim().isEmpty)) {
                    return '$label оруулна уу';
                  }
                  return null;
                },
              )
              : Text(
                controller.text.isNotEmpty ? controller.text : '—',
                style: _readValueStyle,
              ),
    );
  }

  Widget _genderField() {
    const options = ['male', 'female'];
    const labels = {'male': 'Эрэгтэй', 'female': 'Эмэгтэй'};
    return LabeledField(
      label: 'Хүйс',
      child:
          _editing
              ? DropdownButtonFormField<String>(
                initialValue: options.contains(_gender) ? _gender : null,
                style: appInputTextStyle,
                dropdownColor: AppTheme.card,
                borderRadius: BorderRadius.circular(14),
                decoration: appInputDecoration(hint: 'Сонгох'),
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
              : Text(
                labels[_gender] ?? (_gender.isNotEmpty ? _gender : '—'),
                style: _readValueStyle,
              ),
    );
  }

  Widget _birthDateField() {
    return LabeledField(
      label: 'Төрсөн огноо',
      child:
          _editing
              ? PickerField(
                value: _birthDate == null ? null : _formatDate(_birthDate),
                hint: 'Сонгох',
                icon: Icons.calendar_today_outlined,
                onTap: _pickBirthDate,
              )
              : Text(_formatDate(_birthDate), style: _readValueStyle),
    );
  }

  Widget _sheetWrapper({required String title, required Widget child}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.controlBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Text(
                title,
                style: GoogleFonts.onest(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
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
    return LabeledField(
      label: hint,
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,
        style: appInputTextStyle,
        decoration: appInputDecoration(),
        validator:
            required
                ? (v) => v == null || v.trim().isEmpty ? '$hint оруулна уу' : null
                : null,
      ),
    );
  }

  Widget _sheetSubmit(Future<void> Function() onPressed) {
    return MainButton(
      label: 'Хадгалах',
      onPressed: () async {
        try {
          await onPressed();
          if (!mounted) return;
          showAppSnack(context, 'Хадгалагдлаа', ok: true);
        } catch (e) {
          if (!mounted) return;
          showAppSnack(context, 'Алдаа: $e', error: true);
        }
      },
    );
  }

  Widget _sheetDelete(Future<void> Function() onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.danger,
          side: BorderSide(color: AppTheme.danger, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: () async {
          final confirmed = await confirmDanger(
            context,
            title: 'Устгах уу?',
            text: 'Энэ мэдээллийг устгахдаа итгэлтэй байна уу?',
            confirm: 'Устгах',
            cancel: 'Болих',
          );
          if (!confirmed || !mounted) return;
          try {
            await onPressed();
            if (!mounted) return;
            showAppSnack(context, 'Устгагдлаа', ok: true);
          } catch (e) {
            if (!mounted) return;
            showAppSnack(context, 'Алдаа: $e', error: true);
          }
        },
        icon: const Icon(Icons.delete_outline, size: 20),
        label: Text(
          'Устгах',
          style: GoogleFonts.onest(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _dateTile(String label, String value, VoidCallback onTap) {
    return LabeledField(
      label: label,
      child: PickerField(
        value: value,
        hint: label,
        icon: Icons.calendar_today_outlined,
        onTap: onTap,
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
