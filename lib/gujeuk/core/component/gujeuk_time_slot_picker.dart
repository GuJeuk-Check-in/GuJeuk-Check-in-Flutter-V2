import 'package:flutter/material.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_field_label.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_icon.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_time_slot.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/theme/gujeuk_theme.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/utils/korean_time_format.dart';

/// Figma `Time Slot` 섹션 · 라벨과 범례, `오전`/`오후` 그룹별 6열 [GujeukTimeSlot] 그리드, 안내문.
/// 칸에는 `4:30`처럼 숫자만 쓰고, 오전/오후는 그룹 제목으로 나눕니다. 시간이 없는 그룹은 숨깁니다.
/// [reservedTimes]·[pastTimes]에 든 시간은 회색으로 막고, 나머지를 누르면 [onSelected]로 알려줍니다.
/// [onSelected]가 null이면 모든 칸을 회색으로 막습니다.
class GujeukTimeSlotPicker extends StatelessWidget {
  final List<String> times;
  final Set<String> reservedTimes;
  final Set<String> pastTimes;
  final String? selectedTime;
  final ValueChanged<String>? onSelected;

  /// 예약 현황을 불러오는 중. 칸을 흐리게 그리고 누를 수 없게 막습니다.
  final bool isLoading;

  const GujeukTimeSlotPicker({
    super.key,
    required this.times,
    this.reservedTimes = const {},
    this.pastTimes = const {},
    this.selectedTime,
    this.onSelected,
    this.isLoading = false,
  });

  static const _columns = 6;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 한 줄에 다 들어가면 범례를 오른쪽 끝에 두고, 모자라면 범례를 아랫줄로 내립니다.
        // Wrap은 내용 폭만큼만 차지하므로 폭을 끝까지 채워야 범례가 오른쪽 끝으로 갑니다.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: GujeukSpacing.s16,
            runSpacing: GujeukSpacing.s12,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: GujeukSpacing.s16,
                runSpacing: GujeukSpacing.s8,
                children: [
                  const GujeukFieldLabel(
                    label: '몇 시에 이용할 거야?',
                    icon: GujeukIcons.clock,
                  ),
                  if (isLoading) const _LoadingHint(),
                ],
              ),
              const _Legend(),
            ],
          ),
        ),
        const SizedBox(height: GujeukSpacing.s20),
        AnimatedOpacity(
          opacity: isLoading ? 0.4 : 1,
          duration: const Duration(milliseconds: 150),
          child: IgnorePointer(
            ignoring: isLoading,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 다 불러왔는데 칸이 없으면 빈 자리 대신 이유를 알려 줍니다. 못 불러왔을 때는 화면이 따로 알립니다.
                if (times.isEmpty && !isLoading && onSelected != null)
                  Text(
                    '오늘은 더 예약할 수 있는 시간이 없어',
                    style: GujeukTypography.bodyMd.copyWith(
                      color: GujeukColors.textTertiary,
                    ),
                  ),
                for (final (index, group) in _groups().indexed) ...[
                  if (index > 0) const SizedBox(height: GujeukSpacing.s24),
                  _group(group.label, group.times),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: GujeukSpacing.s20),
        Text(
          '1시간 단위로 예약할 수 있어 · 회색 시간은 이미 지났거나 다른 친구가 예약했어',
          style: GujeukTypography.bodyMd.copyWith(
            color: GujeukColors.textTertiary,
          ),
        ),
      ],
    );
  }

  /// 서버 순서를 지키며 오전/오후로 나눕니다. `HH:mm`이 아닌 값은 오후 쪽에 둡니다.
  List<({String label, List<String> times})> _groups() {
    final am = <String>[];
    final pm = <String>[];
    for (final time in times) {
      (KoreanTimeFormat.isAm(time) ?? false ? am : pm).add(time);
    }
    return [
      if (am.isNotEmpty) (label: '오전', times: am),
      if (pm.isNotEmpty) (label: '오후', times: pm),
    ];
  }

  Widget _group(String label, List<String> groupTimes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GujeukTypography.bodyMd.copyWith(
            fontWeight: FontWeight.w700,
            color: GujeukColors.actionPrimary,
          ),
        ),
        const SizedBox(height: GujeukSpacing.s12),
        for (var start = 0; start < groupTimes.length; start += _columns) ...[
          if (start > 0) const SizedBox(height: GujeukSpacing.s24),
          _row(groupTimes, start),
        ],
      ],
    );
  }

  /// 마지막 줄이 6개보다 적어도 슬롯 너비가 다른 줄과 같도록 빈칸을 채웁니다.
  /// 마감 칸은 문구가 한 줄 더 있어 글자가 커지면 먼저 높아지므로, 한 줄의 칸 높이를 가장 높은 칸에 맞춥니다.
  Widget _row(List<String> rowTimes, int start) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var column = 0; column < _columns; column++) ...[
            if (column > 0) const SizedBox(width: GujeukSpacing.s16),
            Expanded(
              child: start + column < rowTimes.length
                  ? _slot(rowTimes[start + column])
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _slot(String time) {
    return GujeukTimeSlot(
      time: time,
      selected: time == selectedTime,
      reserved: reservedTimes.contains(time),
      passed: pastTimes.contains(time),
      onTap: onSelected == null ? null : () => onSelected!(time),
    );
  }
}

/// 예약 현황을 불러오는 동안 라벨 옆에 띄웁니다.
class _LoadingHint extends StatelessWidget {
  const _LoadingHint();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: GujeukSpacing.s8),
        Text(
          '예약 현황을 확인하는 중이야',
          style: GujeukTypography.bodySm.copyWith(
            color: GujeukColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _item(
          '선택 가능',
          GujeukColors.bgField,
          Border.all(color: GujeukColors.borderSubtle),
        ),
        const SizedBox(width: GujeukSpacing.s20),
        _item('선택함', GujeukColors.actionPrimary),
        const SizedBox(width: GujeukSpacing.s20),
        _item('예약 마감', GujeukColors.bgDisabled),
      ],
    );
  }

  Widget _item(String label, Color color, [BoxBorder? border]) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: border,
          ),
        ),
        const SizedBox(width: GujeukSpacing.s8),
        Text(
          label,
          style: GujeukTypography.bodySm.copyWith(
            color: GujeukColors.textTertiary,
          ),
        ),
      ],
    );
  }
}
