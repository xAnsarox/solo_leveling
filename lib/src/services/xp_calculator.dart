// Formula:
//   base       = 30 XP
//   tiempo     = +2 XP por minuto, máximo 40 (20 min)
//   racha      = +2 XP por día de racha, máximo 30 (15 días)
//   primer-dia = +20 XP si es el primer entrenamiento del día
//   repetidos  = -5 XP por cada vez que se haya hecho la rutina en los últimos 7 días, máximo -25 (5 repeticiones)
//
class XpCalculator {
  static const int _baseXp = 30;
  static const int _timeBonusPerMinute = 2;
  static const int _timeBonusMax = 40;
  static const int _streakBonusPerDay = 2;
  static const int _streakBonusMax = 30;
  static const int _firstOfDayBonus = 20;
  static const int _repetitionPenaltyPer = 5;
  static const int _repetitionPenaltyMax = 25;
  static const int _minXp = 5; // La XP mínima que se puede obtener es 5

// Método que calcula el XP ganado 
  static XpBreakdown calculate({
    required int elapsedSeconds,
    required int streak, 
    required bool isFirstOfDay,
    required int repeatedRoutine,
  }) {

    final int minutes = (elapsedSeconds / 60).floor();
    final int timeBonus = (minutes * _timeBonusPerMinute).clamp(0, _timeBonusMax);
    final int streakBonus = (streak > 1)
      ? (streak * _streakBonusPerDay).clamp(0, _streakBonusMax)
      : 0;
    final int firstOfDay = isFirstOfDay ? _firstOfDayBonus : 0;
    final int repetitionPenalty = (repeatedRoutine * _repetitionPenaltyPer).clamp(0, _repetitionPenaltyMax);
    final int raw = _baseXp + timeBonus + streakBonus + firstOfDay - repetitionPenalty;
    final int total = raw < _minXp ? _minXp : raw;

    return XpBreakdown(
      base: _baseXp,
      timeBonus: timeBonus,
      timeMinutes: minutes,
      streakBonus: streakBonus,
      firstOfDayBonus: firstOfDay,
      repetitionPenalty: repetitionPenalty,
      repeatedRoutine: repeatedRoutine,
      total: total,
    );
  }
}

class XpBreakdown {
  final int base;
  final int timeBonus;
  final int timeMinutes;
  final int streakBonus;
  final int firstOfDayBonus;
  final int repetitionPenalty;
  final int repeatedRoutine;
  final int total;

  const XpBreakdown({
    required this.base,
    required this.timeBonus,
    required this.timeMinutes,
    required this.streakBonus,
    required this.firstOfDayBonus,
    required this.repetitionPenalty,
    required this.repeatedRoutine,
    required this.total,
  });
}
