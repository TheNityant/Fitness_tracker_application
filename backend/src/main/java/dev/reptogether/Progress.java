package dev.reptogether;

import java.time.*;
import java.time.temporal.TemporalAdjusters;
import java.util.*;

/** Shared business rules: local calendar days, Monday weeks, one crew credit per day. */
public final class Progress {
  private Progress() {}
  public static LocalDate weekStart(LocalDate today) {
    return today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
  }
  public static int currentStreak(Collection<LocalDate> history, LocalDate today) {
    Set<LocalDate> dates = new HashSet<>(history);
    LocalDate day = dates.contains(today) ? today : today.minusDays(1);
    int count = 0;
    while (dates.contains(day)) { count++; day = day.minusDays(1); }
    return count;
  }
  public static int bestStreak(Collection<LocalDate> history) {
    LocalDate previous = null; int current = 0, best = 0;
    for (LocalDate day : new TreeSet<>(history)) {
      current = previous != null && previous.plusDays(1).equals(day) ? current + 1 : 1;
      best = Math.max(best, current); previous = day;
    }
    return best;
  }
  public static int weeklyCredit(Collection<LocalDate> history, LocalDate today, int goal) {
    LocalDate start = weekStart(today);
    return (int)Math.min(goal, history.stream().distinct()
      .filter(d -> !d.isBefore(start) && !d.isAfter(today)).count());
  }
}
