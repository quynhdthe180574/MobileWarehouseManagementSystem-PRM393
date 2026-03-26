import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
 
// ============================================================
// Model đại diện cho 1 giao dịch đang chờ sync
// ============================================================
class PendingTransaction {
  final String id;       // unique ID: timestamp ms
  final String type;     // "GR" | "GI"
  final String bwart;    // "101" | "201" | "261"
  final String matnr;
  final String werks;
  final String lgort;
  final String menge;
  final DateTime createdAt;
 
  PendingTransaction({
    required this.id,
    required this.type,
    required this.bwart,
    required this.matnr,
    required this.werks,
    required this.lgort,
    required this.menge,
    required this.createdAt,
  });
 
  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'bwart': bwart,
        'matnr': matnr,
        'werks': werks,
        'lgort': lgort,
        'menge': menge,
        'createdAt': createdAt.toIso8601String(),
      };
 
  factory PendingTransaction.fromJson(Map<String, dynamic> json) =>
      PendingTransaction(
        id: json['id'],
        type: json['type'],
        bwart: json['bwart'],
        matnr: json['matnr'],
        werks: json['werks'],
        lgort: json['lgort'],
        menge: json['menge'],
        createdAt: DateTime.parse(json['createdAt']),
      );
}
 
// ============================================================
// Service quản lý offline queue dùng shared_preferences
// ============================================================
class OfflineQueueService {
  static const String _queueKey = 'offline_transaction_queue';
 
  // Thêm 1 transaction vào queue
  Future<void> enqueue(PendingTransaction tx) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getAll();
    list.add(tx);
    final encoded = list.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_queueKey, encoded);
    print('[OfflineQueue] ✅ Saved: ${tx.type} ${tx.matnr} x${tx.menge}');
  }
 
  // Lấy toàn bộ queue
  Future<List<PendingTransaction>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_queueKey) ?? [];
    return raw
        .map((e) => PendingTransaction.fromJson(jsonDecode(e)))
        .toList();
  }
 
  // Xóa 1 item sau khi sync thành công
  Future<void> remove(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getAll();
    list.removeWhere((e) => e.id == id);
    final encoded = list.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_queueKey, encoded);
    print('[OfflineQueue] 🗑 Removed synced: $id');
  }
 
  // Đếm số pending
  Future<int> count() async {
    final list = await getAll();
    return list.length;
  }
}