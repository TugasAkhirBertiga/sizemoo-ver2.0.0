import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main_navigation.dart';
import 'result1.dart';
import 'result2.dart';
import 'result3.dart';
import 'result4.dart';

class ResultPage extends StatefulWidget {
  const ResultPage({Key? key}) : super(key: key);

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  Map<String, dynamic>? _resultData;
  bool _isLoading = true;

  int _currentStep = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _fetchLatestResult();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetchLatestResult() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user != null) {
        final data = await supabase
            .from('scan_history')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (mounted) {
          setState(() {
            _resultData = data;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching result data: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _jumpToStep(int stepIndex) {
    setState(() => _currentStep = stepIndex);
    _pageController.animateToPage(
      stepIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  String _formatDate(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      const months = [
        "Jan",
        "Feb",
        "Mar",
        "Apr",
        "May",
        "Jun",
        "Jul",
        "Aug",
        "Sep",
        "Oct",
        "Nov",
        "Dec",
      ];
      return "${months[date.month - 1]} ${date.day}, ${date.year}";
    } catch (e) {
      return "-";
    }
  }

  String _formatGenderDisplay(String rawGender) {
    final g = rawGender.toLowerCase();
    if (g == 'wanita' || g == 'female') return 'Female';
    if (g == 'pria' || g == 'male') return 'Male';
    return rawGender;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F1E9),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF241B15)),
        ),
      );
    }

    if (_resultData == null) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F1E9),
        body: Center(
          child: Text(
            "No scan data found.",
            style: TextStyle(color: Color(0xFF756759)),
          ),
        ),
      );
    }

    final data = _resultData!;
    final String dateStr = _formatDate(data['created_at'] ?? "");
    final String genderDisplay = _formatGenderDisplay(
      data['gender'] ?? "Female",
    );
    final String heightStr = (data['height'] is num)
        ? (data['height'] as num).round().toString()
        : data['height'].toString();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: Column(
          children: [
            // --- SHARED HEADER (Tanggal | Gender | Height cm) ---
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildCircleButton(
                    icon: Icons.close,
                    onTap: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MainNavigation(initialIndex: 0),
                        ),
                        (route) => false,
                      );
                    },
                  ),
                  Column(
                    children: [
                      const Text(
                        "Your Results",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF241B15),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "$dateStr • $genderDisplay • $heightStr cm",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF756759),
                        ),
                      ),
                    ],
                  ),
                  _buildCircleButton(
                    icon: Icons.ios_share_rounded,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Share link copied")),
                      );
                    },
                  ),
                ],
              ),
            ),

            // --- 4-SEGMENT STEP SLIDER BAR ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: List.generate(4, (index) {
                  final bool isActive = index == _currentStep;
                  final bool isPassed = index < _currentStep;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _jumpToStep(index),
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF241B15)
                              : isPassed
                              ? const Color(0xFF8C5828)
                              : const Color(0xFFDDD1BE),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // --- STEP INDICATOR SUBHEADER ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "STEP ${_currentStep + 1} OF 4",
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF8C5828),
                      letterSpacing: 0.8,
                    ),
                  ),
                  const Text(
                    "Tap a bar to jump",
                    style: TextStyle(fontSize: 11.5, color: Color(0xFF8C7D6B)),
                  ),
                ],
              ),
            ),

            // --- SLIDER CONTENT (4 PAGES) ---
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentStep = index);
                },
                children: [
                  Result1Page(scanData: data, onNextStep: () => _jumpToStep(1)),
                  Result2Page(
                    scanData: data,
                    onPreviousStep: () => _jumpToStep(0),
                    onNextStep: () => _jumpToStep(2),
                  ),
                  Result3Page(
                    scanData: data,
                    onPreviousStep: () => _jumpToStep(1),
                    onNextStep: () => _jumpToStep(3),
                  ),
                  Result4Page(
                    scanData: data,
                    onPreviousStep: () => _jumpToStep(2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFFCF9F5),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE5DDD0)),
        ),
        child: Icon(icon, color: const Color(0xFF241B15), size: 18),
      ),
    );
  }
}
