import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'history_detail_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({Key? key}) : super(key: key);

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List _historyData = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHistoryData();
  }

  Future<void> _fetchHistoryData() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user != null) {
        final data = await supabase
            .from('scan_history')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false);

        if (mounted) {
          setState(() {
            _historyData = List.from(data);
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching history: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatDateTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return "-";
    try {
      final date = DateTime.parse(isoString).toLocal();
      const months = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
      ];
      final int hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final String minute = date.minute.toString().padLeft(2, '0');
      final String period = date.hour >= 12 ? "PM" : "AM";
      return "${months[date.month - 1]} ${date.day}, ${date.year}, $hour12:$minute $period";
    } catch (e) {
      return "-";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF241B15)),
              )
            : RefreshIndicator(
                color: const Color(0xFF241B15),
                onRefresh: _fetchHistoryData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Scan History",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF241B15),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${_historyData.length} saved results",
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF756759),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (_historyData.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF9F5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE5DDD0)),
                          ),
                          child: const Center(
                            child: Text(
                              "No scan history yet.",
                              style: TextStyle(
                                color: Color(0xFF756759),
                                fontSize: 14,
                              ),
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _historyData.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final data = _historyData[index];

                            final String shape =
                                data['body_shape']?.toString() ?? "Unknown";
                            final String size = (data['recommended_size'] ??
                                    data['top_size'] ??
                                    "-")
                                .toString()
                                .toUpperCase();
                            final String dateStr =
                                _formatDateTime(data['created_at']?.toString());

                            final double confValue =
                                (data['confidence'] ?? 0.0) is num
                                    ? (data['confidence'] as num).toDouble()
                                    : 0.0;
                            final String confidenceStr =
                                "${(confValue * 100).round()}%";

                            return _buildHistoryCard(
                              shape: shape,
                              date: dateStr,
                              confidence: confidenceStr,
                              size: size,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        HistoryDetailPage(scanData: data),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHistoryCard({
    required String shape,
    required String date,
    required String confidence,
    required String size,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFCF9F5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5DDD0)),
        ),
        child: Row(
          children: [
            // Kotak Ukuran (Dark Espresso)
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFF241B15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  size,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFF6F1E9),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Nama Body Shape & Tanggal Scan
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shape,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF241B15),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF756759),
                    ),
                  ),
                ],
              ),
            ),

            // Persentase Confidence & Panah
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  confidence,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF8C5828),
                  ),
                ),
                const Text(
                  "confidence",
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF756759),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: Color(0xFF8C7D6B),
            ),
          ],
        ),
      ),
    );
  }
}