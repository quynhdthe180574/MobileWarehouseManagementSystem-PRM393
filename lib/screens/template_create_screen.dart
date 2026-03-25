import 'package:flutter/material.dart';
import '../models/template_model.dart';
import '../services/template_service.dart';

class TemplateCreateScreen extends StatefulWidget {
  const TemplateCreateScreen({super.key});

  @override
  State<TemplateCreateScreen> createState() => _TemplateCreateScreenState();
}

class _TemplateCreateScreenState extends State<TemplateCreateScreen> {
  final TemplateService _templateService = TemplateService();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _movementTypeController = TextEditingController();
  
  final List<TemplateItem> _items = [];
  bool _isLoading = false;

  final List<String> _movementTypes = ['101', '201', '311'];

  @override
  void dispose() {
    _nameController.dispose();
    _movementTypeController.dispose();
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _items.add(TemplateItem(
        material: '',
        quantity: '',
        plant: '',
        storageLocation: '',
      ));
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  void _updateItem(int index, TemplateItem item) {
    setState(() {
      _items[index] = item;
    });
  }

  Future<void> _saveTemplate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one item')),
      );
      return;
    }

    for (int i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.material.isEmpty || 
          item.quantity.isEmpty || 
          item.plant.isEmpty || 
          item.storageLocation.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please complete all fields for item ${i + 1}')),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final template = TemplateModel(
        id: _templateService.generateTemplateId(),
        name: _nameController.text.trim(),
        movementType: _movementTypeController.text,
        items: _items,
      );

      await _templateService.saveTemplate(template);
      
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving template: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _getMovementTypeDescription(String movementType) {
    switch (movementType) {
      case '101':
        return 'Goods Receipt';
      case '201':
        return 'Goods Issue';
      case '311':
        return 'Stock Transfer';
      default:
        return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Template'),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveTemplate,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBasicInfo(),
              const SizedBox(height: 24),
              _buildItemsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBasicInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Template Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Template Name',
                hintText: 'Enter template name',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter template name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Movement Type',
                border: OutlineInputBorder(),
              ),
              items: _movementTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text('$type - ${_getMovementTypeDescription(type)}'),
                );
              }).toList(),
              onChanged: (value) {
                _movementTypeController.text = value ?? '';
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select movement type';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Template Items',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_items.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 48,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No items added',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Click "Add Item" to get started',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return _buildItemCard(index, item);
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildItemCard(int index, TemplateItem item) {
    final materialController = TextEditingController(text: item.material);
    final quantityController = TextEditingController(text: item.quantity);
    final plantController = TextEditingController(text: item.plant);
    final storageLocationController = TextEditingController(text: item.storageLocation);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Item ${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () => _removeItem(index),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: materialController,
              decoration: const InputDecoration(
                labelText: 'Material',
                hintText: 'Enter material number',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                _updateItem(index, item.copyWith(material: value));
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: quantityController,
                    decoration: const InputDecoration(
                      labelText: 'Quantity',
                      hintText: 'Enter quantity',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      _updateItem(index, item.copyWith(quantity: value));
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: plantController,
                    decoration: const InputDecoration(
                      labelText: 'Plant',
                      hintText: 'Enter plant',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      _updateItem(index, item.copyWith(plant: value));
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: storageLocationController,
              decoration: const InputDecoration(
                labelText: 'Storage Location',
                hintText: 'Enter storage location',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                _updateItem(index, item.copyWith(storageLocation: value));
              },
            ),
          ],
        ),
      ),
    );
  }
}

extension TemplateItemCopyWith on TemplateItem {
  TemplateItem copyWith({
    String? material,
    String? quantity,
    String? plant,
    String? storageLocation,
  }) {
    return TemplateItem(
      material: material ?? this.material,
      quantity: quantity ?? this.quantity,
      plant: plant ?? this.plant,
      storageLocation: storageLocation ?? this.storageLocation,
    );
  }
}
