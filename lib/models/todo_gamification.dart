import 'package:flutter/material.dart';

class TodoProgress {
  final int totalXp;
  final int currentStreak;
  final int bestStreak;
  final String? lastCompletedDate;
  final int totalCompletedCount;
  final int onTimeCompletedCount;
  final DateTime? updatedAt;

  const TodoProgress({
    this.totalXp = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.lastCompletedDate,
    this.totalCompletedCount = 0,
    this.onTimeCompletedCount = 0,
    this.updatedAt,
  });

  static const int baseXpPerTodo = 10;
  static const int onTimeBonusXp = 5;

  // Ngưỡng XP cần để lên từ cấp [level] sang [level + 1]: 100 * level.
  static int xpForLevel(int level) => 100 * level;

  int get level {
    var lv = 1;
    var remaining = totalXp;
    while (remaining >= xpForLevel(lv)) {
      remaining -= xpForLevel(lv);
      lv++;
    }
    return lv;
  }

  int get xpInCurrentLevel {
    var lv = 1;
    var remaining = totalXp;
    while (remaining >= xpForLevel(lv)) {
      remaining -= xpForLevel(lv);
      lv++;
    }
    return remaining;
  }

  int get xpRequiredForNextLevel => xpForLevel(level);

  double get levelProgress => xpInCurrentLevel / xpRequiredForNextLevel;

  Map<String, Object?> toMap() {
    return {
      // Bảng todo_progress chỉ giữ duy nhất 1 bản ghi tổng hợp với id = 1
      'id': 1,
      'totalXp': totalXp,
      'currentStreak': currentStreak,
      'bestStreak': bestStreak,
      'lastCompletedDate': lastCompletedDate,
      'totalCompletedCount': totalCompletedCount,
      'onTimeCompletedCount': onTimeCompletedCount,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory TodoProgress.fromMap(Map<String, Object?> map) {
    final updatedStr = map['updatedAt'] as String?;
    return TodoProgress(
      totalXp: (map['totalXp'] as int?) ?? 0,
      currentStreak: (map['currentStreak'] as int?) ?? 0,
      bestStreak: (map['bestStreak'] as int?) ?? 0,
      lastCompletedDate: map['lastCompletedDate'] as String?,
      totalCompletedCount: (map['totalCompletedCount'] as int?) ?? 0,
      onTimeCompletedCount: (map['onTimeCompletedCount'] as int?) ?? 0,
      updatedAt: updatedStr != null ? DateTime.parse(updatedStr) : null,
    );
  }

  TodoProgress copyWith({
    int? totalXp,
    int? currentStreak,
    int? bestStreak,
    String? lastCompletedDate,
    int? totalCompletedCount,
    int? onTimeCompletedCount,
    DateTime? updatedAt,
  }) {
    return TodoProgress(
      totalXp: totalXp ?? this.totalXp,
      currentStreak: currentStreak ?? this.currentStreak,
      bestStreak: bestStreak ?? this.bestStreak,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
      totalCompletedCount: totalCompletedCount ?? this.totalCompletedCount,
      onTimeCompletedCount: onTimeCompletedCount ?? this.onTimeCompletedCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class AchievementDefinition {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int xpBonus;

  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.xpBonus,
  });
}

class UnlockedAchievement {
  final String id;
  final DateTime unlockedAt;

  const UnlockedAchievement({
    required this.id,
    required this.unlockedAt,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'unlockedAt': unlockedAt.toIso8601String(),
    };
  }

  factory UnlockedAchievement.fromMap(Map<String, Object?> map) {
    return UnlockedAchievement(
      id: map['id'] as String,
      unlockedAt: DateTime.parse(map['unlockedAt'] as String),
    );
  }
}

class CompletionReward {
  final int xpGained;
  final bool leveledUp;
  final int newLevel;
  final List<AchievementDefinition> unlockedAchievements;

  const CompletionReward({
    this.xpGained = 0,
    this.leveledUp = false,
    this.newLevel = 1,
    this.unlockedAchievements = const [],
  });

  bool get hasAnyReward =>
      xpGained > 0 || leveledUp || unlockedAchievements.isNotEmpty;
}

abstract final class TodoAchievements {
  static const List<AchievementDefinition> all = [
    AchievementDefinition(
      id: 'first_todo',
      title: 'Bước đầu tiên',
      description: 'Hoàn thành công việc đầu tiên',
      icon: Icons.flag_rounded,
      xpBonus: 20,
    ),
    AchievementDefinition(
      id: 'complete_10',
      title: 'Người hành động',
      description: 'Hoàn thành 10 công việc',
      icon: Icons.bolt_rounded,
      xpBonus: 50,
    ),
    AchievementDefinition(
      id: 'complete_50',
      title: 'Bền bỉ',
      description: 'Hoàn thành 50 công việc',
      icon: Icons.military_tech_rounded,
      xpBonus: 100,
    ),
    AchievementDefinition(
      id: 'complete_100',
      title: 'Bậc thầy To-do',
      description: 'Hoàn thành 100 công việc',
      icon: Icons.workspace_premium_rounded,
      xpBonus: 200,
    ),
    AchievementDefinition(
      id: 'streak_3',
      title: 'Giữ nhịp 3 ngày',
      description: 'Hoàn thành công việc 3 ngày liên tiếp',
      icon: Icons.local_fire_department_rounded,
      xpBonus: 30,
    ),
    AchievementDefinition(
      id: 'streak_7',
      title: 'Tuần lễ năng suất',
      description: 'Hoàn thành công việc 7 ngày liên tiếp',
      icon: Icons.whatshot_rounded,
      xpBonus: 70,
    ),
    AchievementDefinition(
      id: 'streak_30',
      title: 'Kỷ luật thép',
      description: 'Hoàn thành công việc 30 ngày liên tiếp',
      icon: Icons.emoji_events_rounded,
      xpBonus: 200,
    ),
    AchievementDefinition(
      id: 'on_time_5',
      title: 'Đúng hẹn',
      description: 'Hoàn thành 5 công việc đúng hoặc trước hạn',
      icon: Icons.schedule_rounded,
      xpBonus: 40,
    ),
    AchievementDefinition(
      id: 'productive_day',
      title: 'Ngày bứt phá',
      description: 'Hoàn thành từ 5 công việc trong cùng 1 ngày',
      icon: Icons.star_rounded,
      xpBonus: 50,
    ),
  ];

  static AchievementDefinition? findById(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }
}

class GamificationEvaluation {
  final TodoProgress nextProgress;
  final List<UnlockedAchievement> newlyUnlocked;
  final CompletionReward reward;

  const GamificationEvaluation({
    required this.nextProgress,
    required this.newlyUnlocked,
    required this.reward,
  });
}

abstract final class TodoGamificationEngine {
  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static GamificationEvaluation evaluateTodoCompleted({
    required TodoProgress currentProgress,
    required Set<String> unlockedIds,
    required DateTime todoEndDate,
    required bool alreadyAwardedXp,
    required int completedTodayCount,
    required DateTime now,
  }) {
    // Mỗi công việc chỉ cộng XP tối đa 1 lần để tránh bỏ tick rồi tick lại cày điểm
    if (alreadyAwardedXp) {
      return GamificationEvaluation(
        nextProgress: currentProgress,
        newlyUnlocked: const [],
        reward: CompletionReward(newLevel: currentProgress.level),
      );
    }

    final today = DateTime(now.year, now.month, now.day);
    final todayStr = _formatDate(today);
    final yesterdayStr = _formatDate(today.subtract(const Duration(days: 1)));
    final endOnly = DateTime(todoEndDate.year, todoEndDate.month, todoEndDate.day);
    final isOnTime = !endOnly.isBefore(today);

    final baseXp =
        TodoProgress.baseXpPerTodo + (isOnTime ? TodoProgress.onTimeBonusXp : 0);

    final int nextStreak;
    if (currentProgress.lastCompletedDate == todayStr) {
      nextStreak =
          currentProgress.currentStreak == 0 ? 1 : currentProgress.currentStreak;
    } else if (currentProgress.lastCompletedDate == yesterdayStr) {
      nextStreak = currentProgress.currentStreak + 1;
    } else {
      nextStreak = 1;
    }

    final nextBestStreak = nextStreak > currentProgress.bestStreak
        ? nextStreak
        : currentProgress.bestStreak;
    final nextTotalCompleted = currentProgress.totalCompletedCount + 1;
    final nextOnTimeCompleted =
        currentProgress.onTimeCompletedCount + (isOnTime ? 1 : 0);

    final candidates = <String>[
      if (nextTotalCompleted >= 1) 'first_todo',
      if (nextTotalCompleted >= 10) 'complete_10',
      if (nextTotalCompleted >= 50) 'complete_50',
      if (nextTotalCompleted >= 100) 'complete_100',
      if (nextStreak >= 3) 'streak_3',
      if (nextStreak >= 7) 'streak_7',
      if (nextStreak >= 30) 'streak_30',
      if (nextOnTimeCompleted >= 5) 'on_time_5',
      if (completedTodayCount >= 5) 'productive_day',
    ];

    final unlockedDefs = <AchievementDefinition>[];
    final newlyUnlocked = <UnlockedAchievement>[];
    var bonusXp = 0;

    for (final id in candidates) {
      if (unlockedIds.contains(id)) continue;
      final def = TodoAchievements.findById(id);
      if (def == null) continue;
      unlockedDefs.add(def);
      newlyUnlocked.add(UnlockedAchievement(id: id, unlockedAt: now));
      bonusXp += def.xpBonus;
    }

    final totalGained = baseXp + bonusXp;
    final oldLevel = currentProgress.level;
    final nextProgress = currentProgress.copyWith(
      totalXp: currentProgress.totalXp + totalGained,
      currentStreak: nextStreak,
      bestStreak: nextBestStreak,
      lastCompletedDate: todayStr,
      totalCompletedCount: nextTotalCompleted,
      onTimeCompletedCount: nextOnTimeCompleted,
    );
    final newLevel = nextProgress.level;

    return GamificationEvaluation(
      nextProgress: nextProgress,
      newlyUnlocked: newlyUnlocked,
      reward: CompletionReward(
        xpGained: totalGained,
        leveledUp: newLevel > oldLevel,
        newLevel: newLevel,
        unlockedAchievements: unlockedDefs,
      ),
    );
  }
}
