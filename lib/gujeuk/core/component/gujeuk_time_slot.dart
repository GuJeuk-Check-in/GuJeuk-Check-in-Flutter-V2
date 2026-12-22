import 'package:flutter/material.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/theme/gujeuk_theme.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/utils/korean_time_format.dart';

/// Figma `Time Slot` · 시설 예약 시간. [reserved]나 [passed]면 선택할 수 없습니다.
/// [time]은 서버 값(`16:30`)이고, 화면에는 `4:30~5:30`처럼 1시간 범위를 12시간제 숫자로 보여 줍니다.
/// 오전/오후는 [GujeukTimeSlotPicker]의 그룹 제목이 알려 줍니다.
/// [onTap]이 null이어도 같은 회색으로 막습니다. 이때는 아래 문구를 띄우지 않습니다.
class GujeukTimeSlot extends StatelessWidget {
  final String time;
  final bool selected;
  final bool reserved;

  /// 오늘 이미 시작 시간이 지난 칸. 마감 칸과 같은 회색에 문구만 다릅니다.
  final bool passed;
  final VoidCallback? onTap;

  /// 기본은 부모 너비를 채웁니다. 고정하려면 값을 넘기세요.
  final double width;

  const GujeukTimeSlot({
    super.key,
    required this.time,
    this.selected = false,
    this.reserved = false,
    this.passed = false,
    this.onTap,
    this.width = double.infinity,
  });

  @override
  Widget build(BuildContext context) {
    final unavailable = reserved || passed;
    final disabled = unavailable || onTap == null;
    final (background, shadow, timeColor) = disabled
        ? (GujeukColors.bgDisabled, null, GujeukColors.textDisabled)
        : selected
        ? (
            GujeukColors.actionPrimary,
            GujeukShadows.navy3dPressed,
            GujeukColors.textInverse,
          )
        : (
            GujeukColors.bgField,
            GujeukShadows.blue3d8,
            GujeukColors.textPrimary,
          );

    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        width: width,
        constraints: const BoxConstraints(minHeight: 80),
        decoration: BoxDecoration(
          color: background,
          borderRadius: GujeukRadius.fullAll,
          boxShadow: shadow,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // `10:30~11:30`이 칸보다 넓어지면 줄바꿈 대신 글자를 줄입니다.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: GujeukSpacing.s8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  KoreanTimeFormat.hourRange12(time),
                  maxLines: 1,
                  style: GujeukTypography.bodyLg.copyWith(color: timeColor),
                ),
              ),
            ),
            if (unavailable) ...[
              const SizedBox(height: GujeukSpacing.s2),
              Text(
                passed ? '지난 시간' : '예약 마감',
                // 고를 수 없는 이유라 caption(12)보다 크게 둡니다.
                style: GujeukTypography.bodySm.copyWith(
                  color: GujeukColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
