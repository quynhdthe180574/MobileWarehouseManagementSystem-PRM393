import 'package:connectivity_plus/connectivity_plus.dart';
import 'offline_queue_service.dart';
import 'sap_api_service.dart';
 
// ============================================================
// SyncService: lắng nghe mạng, tự động sync khi online
// Gọi startListening() 1 lần trong main()
// ============================================================
class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance; // singleton
  SyncService._internal();
 
  final OfflineQueueService _queueService = OfflineQueueService();
  final SapApiService _apiService = SapApiService();
 
  // Callback để UI lắng nghe kết quả sync
  Function(int synced, int failed)? onSyncComplete;
 
  bool _isSyncing = false; // tránh sync đồng thời nhiều lần
 
  // Bắt đầu lắng nghe thay đổi mạng
  void startListening() {
    Connectivity().onConnectivityChanged.listen((result) async {
      final hasNetwork = result != ConnectivityResult.none;
      if (hasNetwork && !_isSyncing) {
        print('[SyncService] 📶 Network restored — syncing...');
        await syncPendingTransactions();
      }
    });
    print('[SyncService] 👂 Listening for network changes...');
  }
 
  // Kiểm tra mạng tức thì
  Future<bool> hasNetwork() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }
 
  // Sync toàn bộ pending transactions lên SAP
  Future<void> syncPendingTransactions() async {
    if (_isSyncing) return;
    _isSyncing = true;
 
    final pending = await _queueService.getAll();
    if (pending.isEmpty) {
      print('[SyncService] ✅ No pending transactions.');
      _isSyncing = false;
      return;
    }
 
    print('[SyncService] 🔄 Syncing ${pending.length} transaction(s)...');
    int synced = 0;
    int failed = 0;
 
    for (final tx in pending) {
      try {
        // Dùng postGoodsMovement chung — truyền bwart tương ứng
        final mblnr = await _apiService.postGoodsMovement(
          matnr: tx.matnr,
          werks: tx.werks,
          lgort: tx.lgort,
          menge: tx.menge,
          bwart: tx.bwart,
        );
 
        if (mblnr != null) {
          await _queueService.remove(tx.id);
          synced++;
          print('[SyncService] ✅ Synced ${tx.type} ${tx.matnr} → Mblnr: $mblnr');
        } else {
          failed++;
          print('[SyncService] ❌ Failed: ${tx.type} ${tx.matnr}');
        }
      } catch (e) {
        failed++;
        print('[SyncService] ❌ Error: ${tx.id} → $e');
      }
    }
 
    print('[SyncService] Done: $synced synced, $failed failed.');
    onSyncComplete?.call(synced, failed);
    _isSyncing = false;
  }
}