import 'package:flutter/material.dart';

/// Represents an expense category with emoji, icon, and accent color.
class CategoryItem {
  final String id;
  final String name;
  final String emoji;
  final int iconCodePoint;
  final int colorValue;
  final bool isCustom;
  final int sortOrder;

  const CategoryItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.iconCodePoint,
    required this.colorValue,
    this.isCustom = false,
    this.sortOrder = 0,
  });

  Color get color => Color(colorValue);

  IconData get iconData => _knownIcons[id] ?? Icons.category_rounded;

  static const Map<String, IconData> _knownIcons = {
    'restaurants': Icons.lunch_dining_rounded,
    'groceries': Icons.shopping_cart_rounded,
    'fuel': Icons.local_gas_station_rounded,
    'home': Icons.home_rounded,
    'car': Icons.directions_car_rounded,
    'health': Icons.medical_services_rounded,
    'clothes': Icons.checkroom_rounded,
    'telecom': Icons.smartphone_rounded,
    'bills': Icons.lightbulb_rounded,
    'gifts': Icons.card_giftcard_rounded,
    'advance': Icons.account_balance_wallet_rounded,
    'other': Icons.inventory_2_rounded,
  };

  CategoryItem copyWith({
    String? id,
    String? name,
    String? emoji,
    int? iconCodePoint,
    int? colorValue,
    bool? isCustom,
    int? sortOrder,
  }) {
    return CategoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorValue: colorValue ?? this.colorValue,
      isCustom: isCustom ?? this.isCustom,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'emoji': emoji,
      'icon_code_point': iconCodePoint,
      'color_value': colorValue,
      'is_custom': isCustom ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  factory CategoryItem.fromMap(Map<String, dynamic> map) {
    return CategoryItem(
      id: map['id'] as String,
      name: map['name'] as String,
      emoji: map['emoji'] as String,
      iconCodePoint: map['icon_code_point'] as int,
      colorValue: map['color_value'] as int,
      isCustom: (map['is_custom'] as int) == 1,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'emoji': emoji,
      'iconCodePoint': iconCodePoint,
      'colorValue': colorValue,
      'isCustom': isCustom,
      'sortOrder': sortOrder,
    };
  }

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      emoji: json['emoji'] as String,
      iconCodePoint: json['iconCodePoint'] as int? ?? Icons.category.codePoint,
      colorValue: json['colorValue'] as int? ?? 0xFFE6C896,
      isCustom: json['isCustom'] as bool? ?? false,
      sortOrder: json['sortOrder'] as int? ?? 0,
    );
  }

  static List<CategoryItem> get defaults => [
        CategoryItem(
          id: 'restaurants',
          name: 'مطاعم',
          emoji: '🍔',
          iconCodePoint: Icons.lunch_dining_rounded.codePoint,
          colorValue: 0xFFE6C896,
          sortOrder: 0,
        ),
        CategoryItem(
          id: 'groceries',
          name: 'مواد غذائية',
          emoji: '🛒',
          iconCodePoint: Icons.shopping_cart_rounded.codePoint,
          colorValue: 0xFF7CE8FF,
          sortOrder: 1,
        ),
        CategoryItem(
          id: 'fuel',
          name: 'بنزين',
          emoji: '⛽',
          iconCodePoint: Icons.local_gas_station_rounded.codePoint,
          colorValue: 0xFFE6C896,
          sortOrder: 2,
        ),
        CategoryItem(
          id: 'home',
          name: 'البيت',
          emoji: '🏠',
          iconCodePoint: Icons.home_rounded.codePoint,
          colorValue: 0xFF8BE4B4,
          sortOrder: 3,
        ),
        CategoryItem(
          id: 'car',
          name: 'السيارة',
          emoji: '🚗',
          iconCodePoint: Icons.directions_car_rounded.codePoint,
          colorValue: 0xFF7CE8FF,
          sortOrder: 4,
        ),
        CategoryItem(
          id: 'health',
          name: 'صحة',
          emoji: '💊',
          iconCodePoint: Icons.medical_services_rounded.codePoint,
          colorValue: 0xFFFF8A8A,
          sortOrder: 5,
        ),
        CategoryItem(
          id: 'clothes',
          name: 'ملابس',
          emoji: '👕',
          iconCodePoint: Icons.checkroom_rounded.codePoint,
          colorValue: 0xFFC5A3FF,
          sortOrder: 6,
        ),
        CategoryItem(
          id: 'telecom',
          name: 'اتصالات',
          emoji: '📱',
          iconCodePoint: Icons.smartphone_rounded.codePoint,
          colorValue: 0xFF7CE8FF,
          sortOrder: 7,
        ),
        CategoryItem(
          id: 'bills',
          name: 'فواتير',
          emoji: '💡',
          iconCodePoint: Icons.lightbulb_rounded.codePoint,
          colorValue: 0xFFFFD166,
          sortOrder: 8,
        ),
        CategoryItem(
          id: 'gifts',
          name: 'هدايا',
          emoji: '🎁',
          iconCodePoint: Icons.card_giftcard_rounded.codePoint,
          colorValue: 0xFFFF9EBB,
          sortOrder: 9,
        ),
        CategoryItem(
          id: 'advance',
          name: 'سلفة',
          emoji: '💰',
          iconCodePoint: Icons.account_balance_wallet_rounded.codePoint,
          colorValue: 0xFFE6C896,
          sortOrder: 10,
        ),
        CategoryItem(
          id: 'other',
          name: 'أخرى',
          emoji: '📦',
          iconCodePoint: Icons.inventory_2_rounded.codePoint,
          colorValue: 0xFF9EA6B8,
          sortOrder: 11,
        ),
      ];
}
