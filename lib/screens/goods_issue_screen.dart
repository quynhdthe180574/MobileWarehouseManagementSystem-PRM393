import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/template_model.dart';
import '../services/template_service.dart';
import '../services/sap_api_service.dart';
import '../services/offline_queue_service.dart';
import '../services/sync_service.dart';
import 'template_list_screen.dart';
 
class GoodsIssueScreen extends StatefulWidget {
  final TemplateModel? template;
  
  const GoodsIssueScreen({super.key, this.template});
 
  @override
  State<GoodsIssueScreen> createState() => _GoodsIssueScreenState();
}
 
class _GoodsIssueScreenState extends State<GoodsIssueScreen> {
  final _apiService   = SapApiService();
  final _queueService = OfflineQueueService();
  final _syncService  = SyncService();
  final _templateService = TemplateService();
  final _formKey      = GlobalKey<FormState>();
 
  final _matnrCtrl = TextEditingController();
  final _werksCtrl = TextEditingController();
  final _lgortCtrl = TextEditingController();
  final _mengeCtrl = TextEditingController();
 
  bool   _isLoading    = false;
  bool   _isOnline     = true;
  int    _pendingCount = 0;
  String _selectedBwart = '201'; // 201 = Cost Center, 261 = Production
 
  @override
  void initState() {
    super.initState();
    _initializeFromTemplate();
    _checkNetwork();
    _loadPendingCount();
 
    Connectivity().onConnectivityChanged.listen((result) {
      final online = result != ConnectivityResult.none;
      if (mounted) setState(() => _isOnline = online);
      if (online) {
        _syncService.syncPendingTransactions()
            .then((_) { if (mounted) _loadPendingCount(); });
      }
    });
 
    _syncService.onSyncComplete = (synced, _) {
      if (mounted && synced > 0) {
        _loadPendingCount();
        _showSnack('Đã sync $synced giao dịch lên SAP');
      }
    };
  }
 
  @override
  void dispose() {
    _matnrCtrl.dispose(); _werksCtrl.dispose();
    _lgortCtrl.dispose(); _mengeCtrl.dispose();
    super.dispose();
  }

  void _initializeFromTemplate() {
    if (widget.template != null && widget.template!.items.isNotEmpty) {
      final firstItem = widget.template!.items.first;
      _matnrCtrl.text = firstItem.material;
      _mengeCtrl.text = firstItem.quantity;
      _werksCtrl.text = firstItem.plant;
      _lgortCtrl.text = firstItem.storageLocation;
    }
  }

  Future<void> _openTemplateList() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TemplateListScreen()),
    );
    
    if (result == true && mounted) {
      // Refresh if template was used
      setState(() {});
    }
  }
 
  Future<void> _checkNetwork() async {
    final r = await Connectivity().checkConnectivity();
    if (mounted) setState(() => _isOnline = r != ConnectivityResult.none);
  }
 
  Future<void> _loadPendingCount() async {
    final n = await _queueService.count();
    if (mounted) setState(() => _pendingCount = n);
  }
 
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
 
    if (!_isOnline) {
      await _saveOffline();
      setState(() => _isLoading = false);
      return;
    }
 
    try {
      final mblnr = await _apiService.postGoodsMovement(
        matnr: _matnrCtrl.text,
        werks: _werksCtrl.text,
        lgort: _lgortCtrl.text,
        menge: _mengeCtrl.text,
        bwart: _selectedBwart,
      );
      if (mblnr != null) {
        _showSnack('Xuất kho thành công — Mã: $mblnr');
        _clearForm();
      } else {
        _showSnack('Xuất kho thất bại', isError: true);
      }
    } catch (e) {
      if (e.toString().contains('SocketException') ||
          e.toString().contains('DioException')) {
        setState(() => _isOnline = false);
        await _saveOffline();
      } else {
        _showSnack(e.toString().replaceAll('Exception: ', ''), isError: true);
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }
 
  Future<void> _saveOffline() async {
    await _queueService.enqueue(PendingTransaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'GI', bwart: _selectedBwart,
      matnr: _matnrCtrl.text.trim().toUpperCase(),
      werks: _werksCtrl.text.trim(),
      lgort: _lgortCtrl.text.trim(),
      menge: _mengeCtrl.text.trim(),
      createdAt: DateTime.now(),
    ));
    await _loadPendingCount();
    _showSnack('Mất mạng — Đã lưu local, tự sync khi có mạng');
    _clearForm();
  }
 
  void _clearForm() {
    _formKey.currentState?.reset();
    _matnrCtrl.clear(); _werksCtrl.clear();
    _lgortCtrl.clear(); _mengeCtrl.clear();
  }
 
  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(12),
    ));
  }
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Xuất kho (Goods Issue)'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(color: Colors.grey.shade200, height: 0.5),
        ),
        actions: [
          // Use Template button
          IconButton(
            onPressed: _openTemplateList,
            icon: const Icon(Icons.description_outlined),
            tooltip: 'Use Template',
          ),
          if (_pendingCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Stack(clipBehavior: Clip.none, children: [
                const Icon(Icons.cloud_sync_outlined, color: Colors.orange),
                Positioned(
                  top: -4, right: -6,
                  child: Container(
                    width: 16, height: 16,
                    decoration: const BoxDecoration(
                        color: Colors.red, shape: BoxShape.circle),
                    child: Center(child: Text('$_pendingCount',
                        style: const TextStyle(fontSize: 9, color: Colors.white))),
                  ),
                ),
              ]),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(children: [
            if (!_isOnline) _buildOfflineBanner(),
            if (!_isOnline) const SizedBox(height: 12),
 
            _buildHeaderCard(),
            const SizedBox(height: 20),
 
            _buildField(_matnrCtrl, 'Material Number (Matnr)', 'VD: Z_MH_02',
                Icons.inventory_2_outlined, const Color(0xFFFCEBEB), const Color(0xFFA32D2D)),
            const SizedBox(height: 10),
            _buildField(_werksCtrl, 'Plant (Werks)', 'VD: DL21',
                Icons.factory_outlined, const Color(0xFFFCEBEB), const Color(0xFFA32D2D)),
            const SizedBox(height: 10),
            _buildField(_lgortCtrl, 'Storage Location (Lgort)', 'VD: RM10',
                Icons.place_outlined, const Color(0xFFFAEEDA), const Color(0xFF854F0B)),
            const SizedBox(height: 10),
            _buildField(_mengeCtrl, 'Quantity (Menge)', 'VD: 5',
                Icons.numbers_outlined, const Color(0xFFFCEBEB), const Color(0xFFA32D2D),
                keyboardType: TextInputType.number, isNumeric: true),
            const SizedBox(height: 16),
 
            // Chọn loại xuất kho
            _buildBwartSelector(),
            const SizedBox(height: 24),
 
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isOnline
                      ? const Color(0xFFA32D2D)
                      : Colors.orange.shade600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                icon: _isLoading
                    ? const SizedBox(width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Icon(_isOnline
                        ? Icons.outbox_outlined
                        : Icons.save_outlined),
                label: Text(_isLoading
                    ? 'Đang xử lý...'
                    : _isOnline ? 'Post Goods Issue' : 'Lưu Offline',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
 
  Widget _buildOfflineBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Row(children: [
        Icon(Icons.wifi_off_rounded, size: 16, color: Colors.orange.shade700),
        const SizedBox(width: 8),
        Expanded(child: Text(
          'Không có mạng — Giao dịch sẽ lưu local và tự sync khi có mạng.',
          style: TextStyle(fontSize: 12, color: Colors.orange.shade900),
        )),
      ]),
    );
  }
 
  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFCEBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF7C1C1)),
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
              color: const Color(0xFFA32D2D),
              borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.outbox_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Movement Type: 201 / 261',
              style: TextStyle(fontWeight: FontWeight.bold,
                  color: Color(0xFF501313))),
          SizedBox(height: 2),
          Text('Goods Issue — Giảm tồn kho',
              style: TextStyle(fontSize: 13, color: Color(0xFFA32D2D))),
        ]),
      ]),
    );
  }
 
  // Chọn Bwart bằng 2 card — trực quan hơn dropdown
  Widget _buildBwartSelector() {
    return Row(children: [
      Expanded(child: _bwartCard('201', 'Cost Center')),
      const SizedBox(width: 10),
      Expanded(child: _bwartCard('261', 'Production')),
    ]);
  }
 
  Widget _bwartCard(String value, String label) {
    final selected = _selectedBwart == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedBwart = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFCEBEB) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? const Color(0xFFE24B4A) : Colors.grey.shade200,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: Row(children: [
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: selected ? const Color(0xFFA32D2D) : Colors.black87)),
              Text(label, style: TextStyle(
                  fontSize: 11,
                  color: selected ? const Color(0xFFA32D2D) : Colors.grey)),
            ],
          )),
          if (selected)
            const Icon(Icons.check_circle, size: 16, color: Color(0xFFE24B4A)),
        ]),
      ),
    );
  }
 
  Widget _buildField(
    TextEditingController ctrl,
    String label,
    String hint,
    IconData icon,
    Color iconBg,
    Color iconColor, {
    TextInputType keyboardType = TextInputType.text,
    bool isNumeric = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          prefixIcon: Padding(
            padding: const EdgeInsets.all(10),
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                  color: iconBg, borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: iconColor, size: 16),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 54),
          labelText: label,
          hintText: hint,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(0, 14, 14, 14),
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return 'Không được để trống';
          if (isNumeric && (num.tryParse(v) == null || num.parse(v) <= 0)) {
            return 'Vui lòng nhập số dương hợp lệ';
          }
          return null;
        },
      ),
    );
  }
}