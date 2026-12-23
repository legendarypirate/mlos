import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/widgets/screen_header.dart';

class BankScreen extends StatefulWidget {
  @override
  _BankScreenState createState() => _BankScreenState();
}

class _BankScreenState extends State<BankScreen> {
  List<dynamic> bankList = [];

  @override
  void initState() {
    super.initState();
    fetchSubscriptionData();
  }

  Future<void> fetchSubscriptionData() async {
    final response = await ApiClient.post('/api/qpay/qpay');
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      setState(() {
        bankList = data['data']['urls'];
      });
    } else {
      throw Exception('Failed to load subscription data');
    }
  }

  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      print("Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'QPAY ТӨЛБӨР', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                'Банк сонгоно уу',
                style: AppTheme.sectionTitle.copyWith(fontSize: 18),
              ),
            ),
            Expanded(
              child: bankList.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.goldAccent))
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: bankList.length,
                        itemBuilder: (context, index) {
                          final bank = bankList[index];
                          return GestureDetector(
                            onTap: () => _launchURL(bank['link'].toString()),
                            child: Container(
                              decoration: AppTheme.cardDecoration(radius: 14),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.network(
                                    bank['logo'],
                                    width: 50,
                                    height: 40,
                                    fit: BoxFit.contain,
                                  ),
                                  const SizedBox(height: 10),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: Text(
                                      bank['name'],
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.nunito(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.darkText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
