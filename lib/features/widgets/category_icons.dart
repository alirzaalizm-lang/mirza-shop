import 'package:flutter/material.dart';

/// Icons for categories; the category row stores the index (spec §3.3 icon).
class CategoryIcons {
  CategoryIcons._();
  static const List<IconData> all = [
    Icons.restaurant_rounded, // 0 food
    Icons.local_drink_rounded, // 1 beverages
    Icons.egg_alt_rounded, // 2 dairy
    Icons.fastfood_rounded, // 3 snacks
    Icons.cookie_rounded, // 4 chocolate
    Icons.bakery_dining_rounded, // 5 biscuits
    Icons.sports_bar_rounded, // 6 soft drinks
    Icons.emoji_food_beverage_rounded, // 7 juice
    Icons.edit_rounded, // 8 stationery
    Icons.cleaning_services_rounded, // 9 detergents
    Icons.face_retouching_natural_rounded, // 10 cosmetics
    Icons.sanitizer_rounded, // 11 hygiene
    Icons.rice_bowl_rounded, // 12 rice
    Icons.water_drop_rounded, // 13 oil
    Icons.square_rounded, // 14 sugar cubes
    Icons.grain_rounded, // 15 sugar
    Icons.local_fire_department_rounded, // 16 spices
    Icons.spa_rounded, // 17 nuts
    Icons.smoking_rooms_rounded, // 18 tobacco
    Icons.inventory_2_rounded, // 19 canned
    Icons.bubble_chart_rounded, // 20 gum
    Icons.emoji_food_beverage_outlined, // 21 tea
    Icons.coffee_rounded, // 22 coffee
    Icons.ramen_dining_rounded, // 23 pasta
    Icons.category_rounded, // 24 other
    Icons.shopping_bag_rounded,
    Icons.local_grocery_store_rounded,
    Icons.pets_rounded,
    Icons.child_care_rounded,
    Icons.toys_rounded,
    Icons.checkroom_rounded,
    Icons.devices_rounded,
    Icons.lightbulb_rounded,
    Icons.build_rounded,
    Icons.medical_services_rounded,
    Icons.local_florist_rounded,
    Icons.icecream_rounded,
    Icons.set_meal_rounded,
    Icons.kitchen_rounded,
    Icons.card_giftcard_rounded,
  ];

  static IconData of(int? index) => (index != null && index >= 0 && index < all.length) ? all[index] : all[24];

  static const List<int> colors = [
    0xFF00E5FF,
    0xFF2979FF,
    0xFF7C4DFF,
    0xFFD500F9,
    0xFFFF2BD6,
    0xFFFF1744,
    0xFFFF6D00,
    0xFFFFD600,
    0xFF76FF03,
    0xFF00E676,
    0xFF1DE9B6,
    0xFF8D6E63,
    0xFF90A4AE,
    0xFFFFFFFF,
  ];
}
