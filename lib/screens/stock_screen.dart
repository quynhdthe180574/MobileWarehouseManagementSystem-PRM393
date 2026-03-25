import 'package:flutter/material.dart';

import '../models/stock_model.dart';
import '../services/sap_api_service.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final SapApiService _apiService = SapApiService();
  final TextEditingController _searchController = TextEditingController();

  List<StockModel> _allStocks = [];
  List<StockModel> _stocks = [];

  bool _isLoading = false;
  String _errorMessage = '';

  String _selectedPlant = 'All';
  String _selectedStorage = 'All';

  List<String> _plantOptions = ['All'];
  List<String> _storageOptions = ['All'];

  @override
  void initState() {
    super.initState();
    _loadStocks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStocks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final data = await _apiService.getStocks();

      final plants = data
          .map((e) => e.werks.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

      final storages = data
          .map((e) => e.lgort.trim())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

      if (!mounted) return;

      setState(() {
        _allStocks = data;
        _plantOptions = ['All', ...plants];
        _storageOptions = ['All', ...storages];
      });

      _applyFilters();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _allStocks = [];
        _stocks = [];
        _errorMessage = 'Load stocks failed:\n$e';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final keyword = _searchController.text.trim().toLowerCase();

    final filtered = _allStocks.where((item) {
      final matnr = item.matnr.trim().toLowerCase();
      final werks = item.werks.trim().toLowerCase();
      final lgort = item.lgort.trim().toLowerCase();

      final matchSearch = keyword.isEmpty ||
          matnr.contains(keyword) ||
          werks.contains(keyword) ||
          lgort.contains(keyword);

      final matchPlant = _selectedPlant == 'All' ||
          item.werks.trim().toUpperCase() == _selectedPlant.toUpperCase();

      final matchStorage = _selectedStorage == 'All' ||
          item.lgort.trim().toUpperCase() == _selectedStorage.toUpperCase();

      return matchSearch && matchPlant && matchStorage;
    }).toList();

    if (!mounted) return;
    setState(() {
      _stocks = filtered;
      _errorMessage = filtered.isEmpty ? 'Khong tim thay Stock phu hop' : '';
      _isLoading = false;
    });
  }

  void _reset() {
    _searchController.clear();
    setState(() {
      _selectedPlant = 'All';
      _selectedStorage = 'All';
      _errorMessage = '';
    });
    _applyFilters();
  }

  List<String> _getStorageList() {
    if (_selectedPlant == 'All') {
      return _storageOptions;
    }

    final storages = _allStocks
        .where(
          (e) => e.werks.trim().toUpperCase() == _selectedPlant.toUpperCase(),
        )
        .map((e) => e.lgort.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return ['All', ...storages];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text(
          'Warehouse Stock',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          _buildSearchSection(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        children: [
          Container(
            height: 54,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF3D4A80),
                width: 1.4,
              ),
            ),
            child: TextField(
              controller: _searchController,
              enabled: !_isLoading,
              textInputAction: TextInputAction.search,
              onChanged: (_) => _applyFilters(),
              onSubmitted: (_) => _applyFilters(),
              decoration: const InputDecoration(
                hintText: 'Search material / plant / storage...',
                prefixIcon: Icon(Icons.search, color: Colors.grey),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.tune, size: 20, color: Colors.black54),
              const SizedBox(width: 10),
              _buildCompactDropdown(
                label: 'Plant',
                value: _selectedPlant,
                items: _plantOptions,
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedPlant = value;
                    _selectedStorage = 'All';
                  });
                  _applyFilters();
                },
              ),
              const SizedBox(width: 18),
              _buildCompactDropdown(
                label: 'Storage',
                value: _selectedStorage,
                items: _getStorageList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedStorage = value;
                  });
                  _applyFilters();
                },
              ),
              const Spacer(),
              IconButton(
                onPressed: _isLoading ? null : _reset,
                icon: const Icon(Icons.refresh),
                tooltip: 'Reset',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?>? onChanged,
  }) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: items.contains(value) ? value : 'All',
        icon: const Icon(Icons.keyboard_arrow_down, size: 20),
        onChanged: onChanged,
        items: items.map((item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(item),
          );
        }).toList(),
        selectedItemBuilder: (context) {
          return items.map((item) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$label: ',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  item,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            );
          }).toList();
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage.isNotEmpty && _stocks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _errorMessage,
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_stocks.isEmpty) {
      return const Center(
        child: Text('Khong co du lieu stock'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadStocks,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _stocks.length,
        itemBuilder: (context, index) {
          final stock = _stocks[index];
          final qty = double.tryParse(stock.labst) ?? 0;

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xFF2196F3),
                  child: Icon(
                    Icons.inventory_2_outlined,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Material ${stock.matnr}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('Plant: ${stock.werks}'),
                      Text('Storage: ${stock.lgort}'),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Stock'),
                    Text(
                      qty.toStringAsFixed(0),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: qty == 0 ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
