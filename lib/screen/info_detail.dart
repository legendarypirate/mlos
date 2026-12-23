import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_html/flutter_html.dart';

import '../color/color.dart';
import '../screen/qpay.dart';
import '../services/api_client.dart';
import '../widgets/screen_header.dart';

class InfoDetail extends StatefulWidget {
  final int id;

  InfoDetail({required this.id});

  @override
  _InfoDetailState createState() => _InfoDetailState();
}

class _InfoDetailState extends State<InfoDetail> {
  Map<String, dynamic>? _infoData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchInfoData();
  }

  Future<void> fetchInfoData() async {
    try {
      final response = await ApiClient.get('/api/info/${widget.id}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data != null) {
          setState(() {
            _infoData = data;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print("Error fetching data: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'МЭДЭЭНИЙ ДЭЛГЭРЭНГҮЙ', showBack: true),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.goldAccent))
                  : _infoData == null
                      ? Center(
                          child: Text(
                            'Мэдээлэл олдсонгүй',
                            style: GoogleFonts.nunito(color: AppTheme.mutedText),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Container(
                            decoration: AppTheme.cardDecoration(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_infoData!['image'] != null)
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                    child: Image.network(
                                      Url.url + '/assets/${_infoData!['image']}',
                                      height: 200,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _infoData!['title'] ?? 'No Title',
                                        style: GoogleFonts.nunito(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.darkText,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Html(
                                        data: _infoData!['richtext'] ?? '',
                                        style: {
                                          "body": Style(
                                            fontFamily: GoogleFonts.nunito().fontFamily,
                                            color: AppTheme.darkText,
                                            lineHeight: LineHeight(1.5),
                                          ),
                                          "p": Style(
                                            margin: Margins(bottom: Margin(8, Unit.px)),
                                          ),
                                        },
                                      ),
                                      const SizedBox(height: 20),
                                      SizedBox(
                                        height: 44,
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(builder: (context) => BankScreen()),
                                            );
                                          },
                                          style: AppTheme.primaryButtonStyle,
                                          icon: const Icon(Icons.shopping_cart_outlined, color: AppTheme.darkBg),
                                          label: Text(
                                            'ХУДАЛДАН АВАХ',
                                            style: GoogleFonts.nunito(
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1.2,
                                              color: AppTheme.darkBg,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: SizedBox(
                                              height: 44,
                                              child: OutlinedButton.icon(
                                                onPressed: () {},
                                                style: AppTheme.outlinedButtonStyle,
                                                icon: const Icon(Icons.star_outline, color: AppTheme.primaryTeal, size: 18),
                                                label: Text(
                                                  'Үнэлгээ',
                                                  style: GoogleFonts.nunito(
                                                    fontWeight: FontWeight.w600,
                                                    color: AppTheme.primaryTeal,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: SizedBox(
                                              height: 44,
                                              child: OutlinedButton.icon(
                                                onPressed: () {},
                                                style: AppTheme.outlinedButtonStyle,
                                                icon: const Icon(Icons.share_outlined, color: AppTheme.primaryTeal, size: 18),
                                                label: Text(
                                                  'Хуваалцах',
                                                  style: GoogleFonts.nunito(
                                                    fontWeight: FontWeight.w600,
                                                    color: AppTheme.primaryTeal,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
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
    );
  }
}
