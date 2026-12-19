import 'package:flutter/material.dart';

class StoreItem {
  final String id;
  final String name;
  final int price;
  final bool perDay;
  final String category;
  final IconData icon;
  final List<Color> colors;
  const StoreItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.icon,
    required this.colors,
    this.perDay = true,
  });

  String get equipField {
    switch (category) {
      case 'Frame':
        return 'equippedFrameId';
      case 'Seat Frame':
        return 'equippedSeatFrameId';
      case 'Mic Wave':
        return 'equippedMicWaveId';
      case 'Car':
        return 'equippedVehicleId';
      case 'Entry':
        return 'equippedEntryId';
      default:
        return '';
    }
  }
}
