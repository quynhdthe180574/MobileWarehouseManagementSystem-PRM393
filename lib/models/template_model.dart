class TemplateModel {
  final String id;
  final String name;
  final String movementType;
  final List<TemplateItem> items;
  final DateTime? lastUsed;

  TemplateModel({
    required this.id,
    required this.name,
    required this.movementType,
    required this.items,
    this.lastUsed,
  });

  factory TemplateModel.fromJson(Map<String, dynamic> json) {
    return TemplateModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      movementType: json['movementType']?.toString() ?? '',
      items: (json['items'] as List<dynamic>?)
          ?.map((item) => TemplateItem.fromJson(item))
          .toList() ?? [],
      lastUsed: json['lastUsed'] != null 
          ? DateTime.parse(json['lastUsed'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'movementType': movementType,
      'items': items.map((item) => item.toJson()).toList(),
      'lastUsed': lastUsed?.toIso8601String(),
    };
  }

  TemplateModel copyWith({
    String? id,
    String? name,
    String? movementType,
    List<TemplateItem>? items,
    DateTime? lastUsed,
  }) {
    return TemplateModel(
      id: id ?? this.id,
      name: name ?? this.name,
      movementType: movementType ?? this.movementType,
      items: items ?? this.items,
      lastUsed: lastUsed ?? this.lastUsed,
    );
  }

  String get movementTypeDescription {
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
}

class TemplateItem {
  final String material;
  final String quantity;
  final String plant;
  final String storageLocation;
  final String? storageLocationTo; // For Stock Transfer (311)

  TemplateItem({
    required this.material,
    required this.quantity,
    required this.plant,
    required this.storageLocation,
    this.storageLocationTo,
  });

  factory TemplateItem.fromJson(Map<String, dynamic> json) {
    return TemplateItem(
      material: json['material']?.toString() ?? '',
      quantity: json['quantity']?.toString() ?? '',
      plant: json['plant']?.toString() ?? '',
      storageLocation: json['storageLocation']?.toString() ?? '',
      storageLocationTo: json['storageLocationTo']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'material': material,
      'quantity': quantity,
      'plant': plant,
      'storageLocation': storageLocation,
      if (storageLocationTo != null) 'storageLocationTo': storageLocationTo,
    };
  }
}
