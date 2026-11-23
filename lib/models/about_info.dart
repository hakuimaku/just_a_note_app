import 'dart:convert';

import 'package:flutter/services.dart';

class TeamMember {
  final String name;
  final String studentId;
  final String role;

  const TeamMember({
    required this.name,
    required this.studentId,
    required this.role,
  });

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    return TeamMember(
      name: json['name'] as String? ?? '',
      studentId: json['studentId'] as String? ?? '',
      role: json['role'] as String? ?? '',
    );
  }
}

class AboutInfo {
  final String appName;
  final String version;
  final String description;
  final String course;
  final String projectName;
  final String instructor;
  final List<TeamMember> members;

  AboutInfo({
    required this.appName,
    required this.version,
    required this.description,
    required this.course,
    required this.projectName,
    required this.instructor,
    required this.members,
  });

  factory AboutInfo.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    return AboutInfo(
      appName: json['appName'] as String? ?? '',
      version: json['version'] as String? ?? '',
      description: json['description'] as String? ?? '',
      course: json['course'] as String? ?? '',
      projectName: json['projectName'] as String? ?? '',
      instructor: json['instructor'] as String? ?? '',
      members: rawMembers
          .whereType<Map<String, dynamic>>()
          .map(TeamMember.fromJson)
          .toList(),
    );
  }

  static Future<AboutInfo> loadFromAsset([
    String path = 'assets/about.json',
  ]) async {
    final jsonString = await rootBundle.loadString(path);
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    
    return AboutInfo.fromJson(decoded);
  }
}
