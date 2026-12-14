import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/base_scaffold.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/done_box.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/theme/spacing.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/info_check/presentation/home_page.dart';

class ReservationEndPage extends StatefulWidget {
  final ReservationInfo? reservation;

  /// 이 시간이 지나면 버튼을 누르지 않아도 처음 화면으로 돌아갑니다.
  /// 예약자 이름이 다음 친구 앞에 오래 남지 않게 앱 전체 유휴 시간보다 짧게 둡니다.
  final Duration autoReturn;

  const ReservationEndPage({
    super.key,
    this.reservation,
    this.autoReturn = const Duration(seconds: 20),
  });

  @override
  State<ReservationEndPage> createState() => _ReservationEndPageState();
}

class _ReservationEndPageState extends State<ReservationEndPage> {
  Timer? _autoReturnTimer;

  @override
  void initState() {
    super.initState();
    _autoReturnTimer = Timer(widget.autoReturn, _goHome);
  }

  @override
  void dispose() {
    _autoReturnTimer?.cancel();
    super.dispose();
  }

  void _goHome() {
    _autoReturnTimer?.cancel();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomePage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final reservation = widget.reservation;
    // 좁은 화면에서는 바깥 여백을 줄여 예약 정보가 들어갈 폭을 남깁니다.
    final isNarrow = MediaQuery.sizeOf(context).width < 800;
    return BaseScaffold(
      child: Padding(
        padding: EdgeInsets.all(
          isNarrow ? GujeukSpacing.s20 : GujeukSpacing.s100,
        ),
        child: DoneBox(
          title: reservation == null ? '시설 이용 신청이 끝났어' : '시설 예약이 끝났어!',
          smallTitle: reservation == null
              ? '우리 시설을 바로 이용해도 좋아~!'
              : '예약한 시간에 맞춰 놀러 와줘~!',
          buttonTitle: '처음으로!',
          isReservation: reservation,
          onPressed: _goHome,
        ),
      ),
    );
  }
}
