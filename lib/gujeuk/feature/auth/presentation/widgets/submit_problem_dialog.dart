import 'package:flutter/widgets.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_components.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/submit_controller.dart';

/// 서버와 연결이 안 돼 예약할 수 없을 때, 방문 기록만 남길지 묻습니다. "예"를 눌렀을 때만 true입니다.
Future<bool> askVisitOnly(BuildContext context) async {
  final agreed = await GujeukDialog.show(
    context,
    title: '서버와 연결이 안 돼',
    description: '지금은 예약할 수 없어. 방문 기록만 남길까?',
  );
  return agreed == true;
}

/// 제출이 막힌 이유를 모달로 알려줍니다.
/// 칸 아래 에러 문구는 화면 위쪽에 있어 버튼을 누른 자리에서 안 보일 수 있기 때문입니다.
/// [result]가 [SubmitInvalid]·[SubmitFailed]가 아니면 아무것도 띄우지 않습니다.
Future<void> showSubmitProblem(BuildContext context, SubmitResult result) {
  switch (result) {
    case SubmitInvalid(:final messages) when messages.isNotEmpty:
      return GujeukDialog.alert(
        context,
        title: '아직 확인할 게 있어!',
        description: messages.join('\n'),
      );
    case SubmitFailed(:final message):
      return GujeukDialog.alert(
        context,
        title: '앗, 문제가 생겼어',
        description: message,
      );
    default:
      return Future.value();
  }
}
