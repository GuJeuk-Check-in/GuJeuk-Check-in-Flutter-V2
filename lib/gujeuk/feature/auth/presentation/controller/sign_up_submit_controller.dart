import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/done_box.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_components.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/network/server_clock.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/utils/phone_number_formatter.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/data/check_in_submitter.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/data/repository_providers.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/domain/sign_up_repository.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/sign_up_form_controller.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/submit_controller.dart';

final signUpSubmitProvider =
    AsyncNotifierProvider.autoDispose<SignUpSubmitController, void>(
      SignUpSubmitController.new,
    );

/// 처음 온 친구의 회원가입 제출.
class SignUpSubmitController extends SubmitController {
  /// 전체를 검사하고 가입합니다.
  /// 모든 목적은 예약하므로 가입 요청에 시간을 실어 한 번에 예약합니다.
  /// [offline]이면 시간 없이 서버 대신 기기에 저장만 합니다.
  Future<SubmitResult> submit(SignUpTexts texts, {bool offline = false}) async {
    if (isSubmitting) return const SubmitStopped();
    final formController = ref.read(signUpFormProvider.notifier);
    if (!formController.validate(texts, checkTime: !offline)) return invalid();

    final form = ref.read(signUpFormProvider);
    final time = !offline && formController.needsTime ? form.time : null;
    final name = texts.name.trim();
    return run(
      '가입하지 못했어요. 다시 눌러주세요',
      () async {
        final gender = switch (form.gender!) {
          GujeukGender.male => Gender.man,
          GujeukGender.female => Gender.woman,
        };
        final phone = PhoneNumberFormatter.digitsOf(texts.phone);
        final birthDate = SignUpFormController.birthDateOf(texts);
        if (time != null) {
          await ref
              .read(signUpRepositoryProvider)
              .signUp(
                name: name,
                gender: gender,
                phone: phone,
                birthDate: birthDate,
                residence: form.residence!,
                purpose: form.purpose!,
                maleCount: form.maleCount,
                femaleCount: form.femaleCount,
                visitTime: ref.read(serverClockProvider).now(),
                reservationTime: time,
                // 하위 목적을 예약할 때만 보냅니다. 상위 목적은 이름으로 보냅니다.
                subPurposeId: form.subPurpose?.id,
              )
              .timeout(SubmitController.reservationLimit);
        } else if (offline) {
          await ref
              .read(checkInSubmitterProvider)
              .queueUnknownVisitor(
                name: name,
                gender: gender,
                phone: phone,
                birthDate: birthDate,
                residence: form.residence!,
                purpose: form.purpose!,
                maleCount: form.maleCount,
                femaleCount: form.femaleCount,
              );
        } else {
          await ref
              .read(checkInSubmitterProvider)
              .submitSignUp(
                name: name,
                gender: gender,
                phone: phone,
                birthDate: birthDate,
                residence: form.residence!,
                purpose: form.purpose!,
                maleCount: form.maleCount,
                femaleCount: form.femaleCount,
              );
        }
        return SubmitDone(
          time == null
              ? null
              : ReservationInfo(
                  name: name,
                  purpose: form.purposeLabel!,
                  phone: texts.phone.trim(),
                  startTime: time,
                  maleCount: form.maleCount,
                  femaleCount: form.femaleCount,
                ),
        );
      },
      connectionMessage: time == null
          ? null
          : SubmitController.reservationUnknownMessage,
    );
  }
}
