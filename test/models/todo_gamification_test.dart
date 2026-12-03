import 'package:flutter_test/flutter_test.dart';
import 'package:just_a_note_app/models/todo_gamification.dart';

void main() {
  group('TodoProgress - công thức cấp độ & XP', () {
    test('tính đúng cấp độ, XP trong cấp hiện tại và ngưỡng lên cấp', () {
      const p0 = TodoProgress(totalXp: 0);
      expect(p0.level, 1);
      expect(p0.xpInCurrentLevel, 0);
      expect(p0.xpRequiredForNextLevel, 100);

      // Đủ 100 XP → lên cấp 2 (ngưỡng cấp 2 → 3 là 200 XP)
      const p1 = TodoProgress(totalXp: 100);
      expect(p1.level, 2);
      expect(p1.xpInCurrentLevel, 0);
      expect(p1.xpRequiredForNextLevel, 200);

      // 100 + 200 + 50 = 350 XP → cấp 3, dư 50 / 300 XP
      const p2 = TodoProgress(totalXp: 350);
      expect(p2.level, 3);
      expect(p2.xpInCurrentLevel, 50);
      expect(p2.xpRequiredForNextLevel, 300);
    });
  });

  group('TodoGamificationEngine', () {
    test('cộng XP, thưởng đúng hạn, mở khóa first_todo và chặn farm XP khi đã nhận', () {
      final now = DateTime(2026, 12, 3, 10, 0);
      final eval1 = TodoGamificationEngine.evaluateTodoCompleted(
        currentProgress: const TodoProgress(),
        unlockedIds: const {},
        todoEndDate: DateTime(2026, 12, 3),
        alreadyAwardedXp: false,
        completedTodayCount: 1,
        now: now,
      );

      // 10 base + 5 onTime + 20 first_todo = 35 XP
      expect(eval1.reward.xpGained, 35);
      expect(eval1.reward.unlockedAchievements.map((a) => a.id), ['first_todo']);
      expect(eval1.nextProgress.currentStreak, 1);
      expect(eval1.nextProgress.totalCompletedCount, 1);
      expect(eval1.nextProgress.onTimeCompletedCount, 1);

      // Bỏ tích rồi tích lại todo đã từng nhận XP → không cộng thêm XP
      final evalRepeat = TodoGamificationEngine.evaluateTodoCompleted(
        currentProgress: eval1.nextProgress,
        unlockedIds: {'first_todo'},
        todoEndDate: DateTime(2026, 12, 3),
        alreadyAwardedXp: true,
        completedTodayCount: 1,
        now: now,
      );
      expect(evalRepeat.reward.hasAnyReward, isFalse);
      expect(evalRepeat.nextProgress.totalXp, eval1.nextProgress.totalXp);
    });

    test('tăng streak liên tiếp, mở khóa streak_3 và reset streak khi bị ngắt quãng', () {
      final day2Progress = const TodoProgress(
        totalXp: 50,
        currentStreak: 2,
        bestStreak: 2,
        lastCompletedDate: '2026-12-02',
        totalCompletedCount: 2,
      );

      final day3Eval = TodoGamificationEngine.evaluateTodoCompleted(
        currentProgress: day2Progress,
        unlockedIds: {'first_todo'},
        todoEndDate: DateTime(2026, 12, 1), // quá hạn → chỉ +10 base XP
        alreadyAwardedXp: false,
        completedTodayCount: 1,
        now: DateTime(2026, 12, 3, 9, 0),
      );

      expect(day3Eval.nextProgress.currentStreak, 3);
      expect(day3Eval.nextProgress.bestStreak, 3);
      expect(day3Eval.reward.unlockedAchievements.map((a) => a.id), ['streak_3']);
      // 10 base + 30 streak_3 = 40 XP
      expect(day3Eval.reward.xpGained, 40);

      // Bỏ qua ngày 04/12, hoàn thành vào 05/12 → streak về 1, bestStreak vẫn giữ 3
      final brokenEval = TodoGamificationEngine.evaluateTodoCompleted(
        currentProgress: day3Eval.nextProgress,
        unlockedIds: {'first_todo', 'streak_3'},
        todoEndDate: DateTime(2026, 12, 5),
        alreadyAwardedXp: false,
        completedTodayCount: 1,
        now: DateTime(2026, 12, 5, 9, 0),
      );
      expect(brokenEval.nextProgress.currentStreak, 1);
      expect(brokenEval.nextProgress.bestStreak, 3);
    });

    test('kích hoạt leveledUp khi tổng XP vượt ngưỡng lên cấp mới', () {
      final eval = TodoGamificationEngine.evaluateTodoCompleted(
        currentProgress: const TodoProgress(totalXp: 90, totalCompletedCount: 1),
        unlockedIds: {'first_todo'},
        todoEndDate: DateTime(2026, 12, 3),
        alreadyAwardedXp: false,
        completedTodayCount: 1,
        now: DateTime(2026, 12, 3, 11, 0),
      );

      expect(eval.reward.xpGained, 15);
      expect(eval.reward.leveledUp, isTrue);
      expect(eval.reward.newLevel, 2);
      expect(eval.nextProgress.totalXp, 105);
    });
  });
}
