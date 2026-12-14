/// 화면에 보여 줄 시각. 초등학생이 헷갈리지 않게 24시간제 대신 오전/오후로 적습니다.
/// 서버와 주고받는 값은 그대로 `HH:mm`입니다.
abstract final class KoreanTimeFormat {
  /// `16:30` → `오후 4:30`, `09:30` → `오전 9:30`, `12:30` → `오후 12:30`, `00:30` → `오전 12:30`.
  /// `HH:mm` 모양이 아니면 받은 그대로 돌려줍니다.
  static String amPm(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return time;
    final hour = int.tryParse(parts[0]);
    final minute = parts[1];
    if (hour == null || hour < 0 || hour > 23 || minute.length != 2) {
      return time;
    }
    final period = hour < 12 ? '오전' : '오후';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$period $hour12:$minute';
  }
}
