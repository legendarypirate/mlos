import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../color/color.dart';
import '../services/api_client.dart';
import '../widgets/screen_header.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  bool _anonymous = true;
  bool _loading = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      final username = prefs.getString('user_name');

      final response = await ApiClient.post(
        '/api/feedback/public',
        body: {
          'message': _messageController.text.trim(),
          'is_anonymous': _anonymous,
          'user_id': userId,
          'username': username,
        },
      );

      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        _messageController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Санал хүсэлт амжилттай илгээгдлээ'),
            backgroundColor: AppTheme.snackSuccess,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(json['message'] ?? 'Илгээхэд алдаа гарлаа'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Алдаа: $e'), backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'САНАЛ ХҮСЭЛТ', showBack: true),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Таны санал', style: AppTheme.cardTitle),
                        const SizedBox(height: 4),
                        Text(
                          'Бид таны саналыг үнэлж хариу өгнө',
                          style: GoogleFonts.onest(fontSize: 13, color: AppTheme.mutedText),
                        ),
                        const SizedBox(height: 16),
                        Text('САНАЛ ХҮСЭЛТ', style: AppTheme.labelStyle),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _messageController,
                          maxLines: 6,
                          style: GoogleFonts.onest(fontSize: 15, color: AppTheme.darkText),
                          decoration: AppTheme.inputDecoration(
                            hint: 'Санал хүсэлтээ бичнэ үү...',
                            prefixIcon: Icon(
                              Icons.chat_bubble_outline,
                              color: AppTheme.navInactive,
                              size: 20,
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Саналын текст оруулна уу';
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppTheme.primaryTeal,
                          checkColor: AppTheme.darkBg,
                          title: Text(
                            'Аноним илгээх',
                            style: GoogleFonts.onest(fontSize: 14, color: AppTheme.darkText),
                          ),
                          value: _anonymous,
                          onChanged: (v) => setState(() => _anonymous = v ?? true),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 44,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _submit,
                            style: AppTheme.primaryButtonStyle,
                            child: _loading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppTheme.darkBg,
                                    ),
                                  )
                                : Text(
                                    'ИЛГЭЭХ',
                                    style: GoogleFonts.onest(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.5,
                                      color: AppTheme.darkBg,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
