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
  final Map<int, Map<String, TextEditingController>> _controllers = {};
  bool _isLoading = false;

  final List<String> _movementTypes = ['101', '201', '261', '311'];

  @override
  void dispose() {
    _nameController.dispose();
    _movementTypeController.dispose();
    
    // Dispose all item controllers
    for (final controllers in _controllers.values) {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
    
    super.dispose();
  }

  void _addItem() {
    setState(() {
      final newIndex = _items.length;
      _items.add(TemplateItem(
        material: '',
        quantity: '',
        plant: '',
        storageLocation: '',
      ));
      
      // Create controllers for the new item
      _controllers[newIndex] = {
        'material': TextEditingController(),
        'quantity': TextEditingController(),
        'plant': TextEditingController(),
        'storageLocation': TextEditingController(),
        'storageLocationTo': TextEditingController(),
      };
    });
  }

  void _removeItem(int index) {
    setState(() {
      // Dispose controllers for removed item
      if (_controllers.containsKey(index)) {
        for (final controller in _controllers[index]!.values) {
          controller.dispose();
        }
        _controllers.remove(index);
      }
      
      _items.removeAt(index);
      
      // Reindex controllers after removal
      final newControllers = <int, Map<String, TextEditingController>>{};
      for (int i = 0; i < _items.length; i++) {
        if (i < index && _controllers.containsKey(i)) {
          newControllers[i] = _controllers[i]!;
        } else if (i >= index && _controllers.containsKey(i + 1)) {
          newControllers[i] = _controllers[i + 1]!;
        }
      }
      _controllers.clear();
      _controllers.addAll(newControllers);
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

    // Create items from controllers data
    final templateItems = <TemplateItem>[];
    for (int i = 0; i < _items.length; i++) {
      if (_controllers.containsKey(i)) {
        final controllers = _controllers[i]!;
        final material = controllers['material']!.text.trim();
        final quantity = controllers['quantity']!.text.trim();
        final plant = controllers['plant']!.text.trim();
        final storageLocation = controllers['storageLocation']!.text.trim();
        final storageLocationTo = controllers['storageLocationTo']!.text.trim();
        
        // For Stock Transfer (311), storageLocationTo is required
        if (material.isEmpty || 
            quantity.isEmpty || 
            plant.isEmpty || 
            storageLocation.isEmpty ||
            (_movementTypeController.text == '311' && storageLocationTo.isEmpty)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Please complete all fields for item ${i + 1}')),
          );
          return;
        }
        
        templateItems.add(TemplateItem(
          material: material,
          quantity: quantity,
          plant: plant,
          storageLocation: storageLocation,
          storageLocationTo: storageLocationTo.isNotEmpty ? storageLocationTo : null,
        ));
      }
    }

    setState(() => _isLoading = true);

    try {
      final template = TemplateModel(
        id: _templateService.generateTemplateId(),
        name: _nameController.text.trim(),
        movementType: _movementTypeController.text,
        items: templateItems,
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
        return 'Goods Issue - Cost Center';
      case '261':
        return 'Goods Issue - Production';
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
    // Get existing controllers or create new ones if they don't exist
    if (!_controllers.containsKey(index)) {
      _controllers[index] = {
        'material': TextEditingController(text: item.material),
        'quantity': TextEditingController(text: item.quantity),
        'plant': TextEditingController(text: item.plant),
        'storageLocation': TextEditingController(text: item.storageLocation),
        'storageLocationTo': TextEditingController(text: item.storageLocationTo ?? ''),
      };
    }
    
    final materialController = _controllers[index]!['material']!;
    final quantityController = _controllers[index]!['quantity']!;
    final plantController = _controllers[index]!['plant']!;
    final storageLocationController = _controllers[index]!['storageLocation']!;
    final storageLocationToController = _controllers[index]!['storageLocationTo']!;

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
                labelText: 'Storage Location From',
                hintText: 'Enter storage location',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                _updateItem(index, item.copyWith(storageLocation: value));
              },
            ),
            // Show "Storage Location To" field only for Stock Transfer (311)
            if (_movementTypeController.text == '311') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: storageLocationToController,
                decoration: const InputDecoration(
                  labelText: 'Storage Location To',
                  hintText: 'Enter destination storage location',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  _updateItem(index, item.copyWith(storageLocationTo: value));
                },
              ),
            ],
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
    String? storageLocationTo,
  }) {
    return TemplateItem(
      material: material ?? this.material,
      quantity: quantity ?? this.quantity,
      plant: plant ?? this.plant,
      storageLocation: storageLocation ?? this.storageLocation,
      storageLocationTo: storageLocationTo ?? this.storageLocationTo,
    );
  }
}
