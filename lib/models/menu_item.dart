import 'package:flutter/material.dart';

class MenuItem {
  final String title;
  final String path;
  final IconData icon;
  final Color color;

  const MenuItem({
    required this.title,
    required this.path,
    required this.icon,
    required this.color,
  });
}
