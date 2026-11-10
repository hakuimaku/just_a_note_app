import 'package:flutter/material.dart';

class Tag {
  final int id;
  final String name;
  final Color color;

  Tag({
    required this.id,
    required this.name,
    this.color = Colors.blue});
}