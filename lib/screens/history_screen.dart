import 'package:flutter/material.dart';
import '../models/goods_movement_model.dart';
import '../services/sap_api_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final SapApiService _apiService = SapApiService();

  List<GoodsMovementModel> _movements = [];
  bool _isLoading = false;
  String _errorMessage = '';

  // ── Filter state ──────────────────────────────────────────
  String _filterMatnr = '';
  String _filterBwart = 'ALL';

  // Client-side filter (Material search + Bwart fallback)
  List<GoodsMovementModel> get _filteredMovements {
    return _movements.where((item) {
      final matchMatnr = _filterMatnr.isEmpty ||
          item.matnr.toLowerCase().contains(_filterMatnr.toLowerCase());
      final matchBwart =
          _filterBwart == 'ALL' || item.bwart == _filterBwart;
      return matchMatnr && matchBwart;
    }).toList();
  }
  // ─────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _loadHistory(); // Gọi API ngay khi màn hình khởi tạo
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Gửi Bwart filter lên SAP để filter ở DB level
      final bwartFilter = _filterBwart == 'ALL' ? null : _filterBwart;
      final data = await _apiService.fetchMovementHistory(
        bwart: bwartFilter,
        maxResults: 300,
      );
      setState(() => _movements = data);
    } catch (e) {
      setState(() => _errorMessage = 'Không tải được lịch sử:\n$e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── Helpers ───────────────────────────────────────────────
  String _getBadgeLabel(String bwart) {
    switch (bwart) {
      case '101':
      case '501':
        return 'GR';
      case '201':
      case '261':
        return 'GI';
      default:
        return bwart;
    }
  }

  _MovementStyle _getStyle(String bwart) {
    switch (bwart) {
      case '101':
      case '501':
        return _MovementStyle(
          color: Colors.green,
          icon: Icons.add_box_outlined,
        );
      case '201':
      case '261':
        return _MovementStyle(
          color: Colors.red,
          icon: Icons.outbox_outlined,
        );
      default:
        return _MovementStyle(
          color: Colors.grey,
          icon: Icons.history,
        );
    }
  }

  String _formatDocumentNumber(String? mblnr) {
    if (mblnr == null || mblnr.isEmpty) return 'Không có chứng từ';
    return 'Chứng từ: $mblnr';
  }
  // ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử giao dịch'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // ── Filter bar ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              children: [
                // TextField tìm Material
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Tìm Material...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      isDense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 10),
                    ),
                    onChanged: (val) =>
                        setState(() => _filterMatnr = val.trim()),
                  ),
                ),
                const SizedBox(width: 8),
                // Dropdown Movement Type
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _filterBwart,
                      borderRadius: BorderRadius.circular(10),
                      items: const [
                        DropdownMenuItem(
                            value: 'ALL', child: Text('Tất cả')),
                        DropdownMenuItem(
                            value: '501', child: Text('GR (501)')),
                        DropdownMenuItem(
                            value: '101', child: Text('GR (101)')),
                        DropdownMenuItem(
                            value: '201', child: Text('GI (201)')),
                        DropdownMenuItem(
                            value: '261', child: Text('GI (261)')),
                      ],
                      onChanged: (val) {
                          setState(() => _filterBwart = val!);
                          _loadHistory(); // Gọi lại SAP với filter mới
                        },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Result count ────────────────────────────────
          if (!_isLoading && _errorMessage.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${_filteredMovements.length} giao dịch',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ),
            ),

          // ── Error message ────────────────────────────────
          if (_errorMessage.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _errorMessage,
                style:
                    const TextStyle(color: Colors.red, fontSize: 16),
                textAlign: TextAlign.center,
              ),
            ),

          // ── List ─────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredMovements.isEmpty
                    ? const Center(
                        child: Text(
                          'Không có giao dịch nào',
                          style:
                              TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadHistory,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          itemCount: _filteredMovements.length,
                          itemBuilder: (context, index) {
                            final item = _filteredMovements[index];
                            final style = _getStyle(item.bwart);
                            final badgeLabel = _getBadgeLabel(item.bwart);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                leading: CircleAvatar(
                                  radius: 28,
                                  backgroundColor:
                                      style.color.withOpacity(0.15),
                                  child: Icon(style.icon,
                                      color: style.color, size: 28),
                                ),
                                title: Text(
                                  item.matnr,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatDocumentNumber(item.mblnr),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey[800],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Loại: ${item.bwart} | SL: ${item.menge} | '
                                      '${item.werks}/${item.lgort}',
                                      style:
                                          TextStyle(color: Colors.grey[700]),
                                    ),
                                  ],
                                ),
                                // ── Badge nhãn chữ GR / GI / Transfer ──
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: style.color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: style.color.withOpacity(0.4)),
                                  ),
                                  child: Text(
                                    badgeLabel,
                                    style: TextStyle(
                                      color: style.color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ── Helper class ────────────────────────────────────────────
class _MovementStyle {
  final Color color;
  final IconData icon;
  const _MovementStyle({required this.color, required this.icon});
}