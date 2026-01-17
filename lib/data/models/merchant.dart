import 'dart:convert';

/// Merchant model
class Merchant {
  final String id;
  final String name;
  final String phone;
  final String merchantCode;
  final DateTime createdAt;

  Merchant({
    required this.id,
    required this.name,
    required this.phone,
    required this.merchantCode,
    required this.createdAt,
  });

  factory Merchant.fromMap(Map<String, dynamic> map) {
    return Merchant(
      id: map['id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String,
      merchantCode: map['merchant_code'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'merchant_code': merchantCode,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Merchant.fromJson(String source) =>
      Merchant.fromMap(json.decode(source) as Map<String, dynamic>);

  String toJson() => json.encode(toMap());

  Merchant copyWith({
    String? id,
    String? name,
    String? phone,
    String? merchantCode,
    DateTime? createdAt,
  }) {
    return Merchant(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      merchantCode: merchantCode ?? this.merchantCode,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'Merchant(id: $id, name: $name, code: $merchantCode)';
  }
}
