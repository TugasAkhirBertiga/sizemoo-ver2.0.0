import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'scan_preparation_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final PageController _tipController = PageController();
  int _currentTipIndex = 0;

  final List<String> _quickTips = [
    "Wear fitted clothes when scanning so your waist is read accurately.",
    "Keep the camera at waist level and stand 2–3 meters away so your whole body stays in frame.",
    "Stand straight, facing the camera, with your arms slightly open and feet shoulder-width apart.",
    "Use bright lighting and a plain background to improve scanning accuracy.",
  ];

  String _userName = "User";
  DateTime? _lastScanDate;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserAndLastScan();
  }

  Future<void> _fetchUserAndLastScan() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user != null) {
        final metadata = user.userMetadata;
        final String? fullName =
            metadata?['full_name'] ??
            metadata?['name'] ??
            metadata?['display_name'];

        if (fullName != null && fullName.trim().isNotEmpty) {
          _userName = fullName.trim().split(' ').first;
        } else if (user.email != null) {
          _userName = user.email!.split('@').first;
        }

        final response = await supabase
            .from('scan_history')
            .select('created_at')
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (response != null && response['created_at'] != null) {
          _lastScanDate = DateTime.parse(response['created_at']).toLocal();
        }
      }
    } catch (e) {
      debugPrint("Error fetching home data: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatShortDate(DateTime date) {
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
    return "${months[date.month - 1]} ${date.day}";
  }

  void _nextTip() {
    final nextIndex = (_currentTipIndex + 1) % _quickTips.length;
    _tipController.animateToPage(
      nextIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _tipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    int daysLeft = 30;
    double progressValue = 0.0;
    String lastScanText = "No scan history yet. Take your first scan!";

    if (_lastScanDate != null) {
      final daysPassed = DateTime.now().difference(_lastScanDate!).inDays;
      daysLeft = (30 - daysPassed).clamp(0, 30);
      progressValue = (daysPassed / 30).clamp(0.05, 1.0);
      lastScanText =
          "Last scan: ${_formatShortDate(_lastScanDate!)}. Scan again this month to stay up to date.";
    }

    // Ukuran responsif berdasarkan lebar layar (HP ~360-412dp, Tablet >= 600dp)
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isTablet = screenWidth >= 600;
    final double logoSize = (screenWidth * 0.135).clamp(52.0, 80.0);
    final double headerHeight = (screenWidth * 0.085).clamp(34.0, 52.0);
    final double headerGap = isTablet ? 18.0 : 14.0;
    final double sectionGap = isTablet ? 28.0 : 22.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- 1. HEADER LOGO & TITLE (RESPONSIVE) ---
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(logoSize * 0.25),
                    child: Image.asset(
                      'assets/logos/icon_bg.png',
                      width: logoSize,
                      height: logoSize,
                      fit: BoxFit.contain,
                    ),
                  ),
                  SizedBox(width: headerGap),
                  Flexible(
                    child: Image.asset(
                      'assets/logos/header.png',
                      height: headerHeight,
                      fit: BoxFit.contain,
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ],
              ),
              SizedBox(height: sectionGap),

              // --- 2. CARD GREETING & LAST SCAN PROGRESS ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE6DA),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCF9F5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.access_time_rounded,
                        color: Color(0xFF8C5828),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isLoading ? "Hi..." : "Hi, $_userName!",
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF2B1E16),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            lastScanText,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF756759),
                              height: 1.35,
                            ),
                          ),
                          if (_lastScanDate != null) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: progressValue,
                                      minHeight: 5,
                                      backgroundColor: const Color(0xFFDDD1BE),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            Color(0xFF2B1E16),
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "$daysLeft days left",
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF8C5828),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- 3. SCAN ILLUSTRATION ---
              Container(
                width: double.infinity,
                height: 230,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE6DA),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Image.asset(
                        'assets/illustration.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.accessibility_new_rounded,
                              size: 130,
                              color: Color(0xFF8C5828),
                            ),
                      ),
                    ),
                    Positioned(
                      top: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCF9F5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "33 body points",
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF2B1E16),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- 4. MAIN HEADLINE ---
              const Text(
                "Find your perfect size & outfit from just 1 photo.",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2B1E16),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 20),

              // --- 5. SWIPEABLE QUICK TIP CARD ---
              Container(
                height: 112,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCF9F5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE5DDD0)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE6DA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.wb_sunny_outlined,
                        color: Color(0xFF8C5828),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: PageView.builder(
                        controller: _tipController,
                        itemCount: _quickTips.length,
                        onPageChanged: (index) {
                          setState(() {
                            _currentTipIndex = index;
                          });
                        },
                        itemBuilder: (context, index) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "QUICK TIP • ${index + 1}/${_quickTips.length}",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF8C5828),
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _quickTips[index],
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF2B1E16),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _nextTip,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE6DA),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF2B1E16),
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- 6. START SCAN BUTTON ---
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ScanPreparationPage(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.camera_alt_outlined,
                    color: Color(0xFFF6F1E9),
                    size: 20,
                  ),
                  label: const Text(
                    "Start Scan",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF6F1E9),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B1E16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
