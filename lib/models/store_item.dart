import 'package:flutter/material.dart';

class StoreItem {
  final String name;
  final int price;
  final bool perDay;
  final String category;
  final IconData icon;
  final List<Color> colors;
  const StoreItem({required this.name, required this.price, required this.category, required this.icon, required this.colors, this.perDay = true});
}
