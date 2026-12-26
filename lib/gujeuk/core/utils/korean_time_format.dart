/// 화면에 보여 줄 시각. 예약 현황과 같게 24시간제 `17시 30분`으로 적습니다.
/// 서버와 주고받는 값은 그대로 `HH:mm`입니다.
abstract final class KoreanTimeFormat {
  /// 오전이면 true. `HH:mm` 모양이 아니면 null.
  static bool? isAm(String time) {
    final parsed = _parse(time);
    return parsed == null ? null : parsed.hour < 12;
  }

  /// 1시간 예약의 시작~끝 시각.
  /// `09:30` → `9시 30분 ~ 10시 30분`, `17:30` → `17시 30분 ~ 18시 30분`.
  /// `HH:mm` 모양이 아니면 받은 그대로 돌려줍니다.
  static String hourRange(String time) {
    final start = _parse(time);
    if (start == null) return time;
    final (:hour, :minute) = start;
    return '$hour시 $minute분 ~ ${(hour + 1) % 24}시 $minute분';
  }

  static ({int hour, String minute})? _parse(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = parts[1];
    if (hour == null || hour < 0 || hour > 23 || minute.length != 2) {
      return null;
    }
    return (hour: hour, minute: minute);
  }
}
