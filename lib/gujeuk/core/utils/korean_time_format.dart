/// 화면에 보여 줄 시각. 초등학생이 헷갈리지 않게 24시간제 대신 오전/오후로 적습니다.
/// 서버와 주고받는 값은 그대로 `HH:mm`입니다.
abstract final class KoreanTimeFormat {
  /// `16:30` → `오후 4:30`, `09:30` → `오전 9:30`, `12:30` → `오후 12:30`, `00:30` → `오전 12:30`.
  /// `HH:mm` 모양이 아니면 받은 그대로 돌려줍니다.
  static String amPm(String time) {
    final parsed = _parse(time);
    if (parsed == null) return time;
    return '${parsed.isAm ? '오전' : '오후'} ${parsed.clock}';
  }

  /// 오전이면 true. `HH:mm` 모양이 아니면 null.
  static bool? isAm(String time) => _parse(time)?.isAm;

  /// 1시간 예약 칸에 쓰는 시작~끝 시각. 오전/오후는 빼고 12시간제 숫자만 씁니다.
  /// `09:30` → `9:30~10:30`, `11:30` → `11:30~12:30`, `16:30` → `4:30~5:30`.
  /// `HH:mm` 모양이 아니면 받은 그대로 돌려줍니다.
  static String hourRange12(String time) {
    final start = _parse(time);
    if (start == null) return time;
    final hour = int.parse(time.split(':')[0]);
    final minute = time.split(':')[1];
    final end = _parse(
      '${((hour + 1) % 24).toString().padLeft(2, '0')}:$minute',
    )!;
    return '${start.clock}~${end.clock}';
  }

  static ({bool isAm, String clock})? _parse(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = parts[1];
    if (hour == null || hour < 0 || hour > 23 || minute.length != 2) {
      return null;
    }
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return (isAm: hour < 12, clock: '$hour12:$minute');
  }
}
