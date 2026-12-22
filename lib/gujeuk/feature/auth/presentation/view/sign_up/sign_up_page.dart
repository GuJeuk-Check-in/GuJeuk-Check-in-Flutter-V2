import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_components.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/theme/gujeuk_theme.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/sign_up_form_controller.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/sign_up_submit_controller.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/sign_up_text_fields.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/submit_controller.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/view/reservation/reservation_end_page.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/widgets/bottom.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/widgets/header.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/widgets/middle.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/widgets/submit_problem_dialog.dart';

class SignUpPage extends ConsumerStatefulWidget {
  /// 이름 확인 화면에서 적은 이름. 이름 칸에 미리 채워 둡니다.
  /// 이름 확인을 건너뛴 장애 중 접수면 빈 값입니다.
  final String name;

  /// 서버와 연결이 안 돼 회원인지 확인하지 못한 친구인지.
  /// 정보를 모두 받아 기기에 저장하고, 시간 없이 접수합니다.
  final bool offline;

  const SignUpPage({super.key, required this.name, this.offline = false});

  /// 웹과 같은 카드 최대 너비. 1920 화면에서 좌우 448씩 여백이 생깁니다.
  /// 고정 여백 대신 최대 너비로 잡아 작은 화면에서도 깨지지 않게 합니다.
  static const double _cardMaxWidth = 1232;

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  /// 칸을 고치면 그 칸에 떠 있던 에러를 지웁니다.
  late final SignUpTextFields _fields = SignUpTextFields(
    initialName: widget.name,
    onEdited: (field) =>
        ref.read(signUpFormProvider.notifier).clearError(field),
  );

  /// 검증에 걸린 칸으로 스크롤하려고 각 항목 위젯에 붙이는 키.
  final _fieldKeys = {
    for (final field in SignUpField.values) field: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    ref.read(signUpFormProvider.notifier).offline = widget.offline;
  }

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    final submit = ref.read(signUpSubmitProvider.notifier);
    var result = await submit.submit(_fields.values, offline: widget.offline);
    if (!mounted) return;
    if (result is SubmitVisitOnlyOffer) {
      if (!await askVisitOnly(context) || !mounted) return;
      result = await submit.submit(_fields.values, offline: true);
      if (!mounted) return;
    }
    if (result is! SubmitDone) {
      await showSubmitProblem(context, result);
      // 제출 버튼은 폼 맨 아래라, 모달을 닫으면 첫 번째로 걸린 칸을 보여줍니다.
      if (result is SubmitInvalid) _scrollToFirstError();
      return;
    }
    final reservation = result.reservation;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ReservationEndPage(reservation: reservation),
      ),
    );
  }

  void _scrollToFirstError() {
    if (!mounted) return;
    final errors = ref.read(signUpFormProvider).errors;
    for (final field in SignUpField.values) {
      if (!errors.containsKey(field)) continue;
      final fieldContext = _fieldKeys[field]!.currentContext;
      if (fieldContext == null) continue;
      Scrollable.ensureVisible(
        fieldContext,
        alignment: 0.1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      return;
    }
  }

  /// 직접 적은 내용이 있으면 지워진다고 한 번 묻고 돌아갑니다.
  Future<void> _onBack() async {
    final navigator = Navigator.of(context);
    if (_fields.hasTypedInput) {
      final leave = await GujeukDialog.show(
        context,
        title: '정말 돌아갈까?',
        description: '돌아가면 지금까지 적은 내용이 모두 지워져',
        cancelLabel: '계속 적기',
        confirmLabel: '돌아가기',
      );
      if (leave != true || !mounted) return;
    }
    navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final submit = ref.watch(signUpSubmitProvider);
    return BaseScaffold(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: GujeukSpacing.s40),
        child: Container(
          constraints: const BoxConstraints(maxWidth: SignUpPage._cardMaxWidth),
          padding: EdgeInsets.all(GujeukSpacing.s48),
          decoration: BoxDecoration(
            border: Border.all(color: GujeukColors.borderCard, width: 4),
            boxShadow: GujeukShadows.card,
            color: GujeukColors.bgSurface,
            borderRadius: BorderRadius.circular(GujeukRadius.xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Header(title: '구즉 청소년문화의 집에 온걸 환영해~!', onBack: _onBack),
              if (widget.offline) ...[
                const SizedBox(height: GujeukSpacing.s16),
                Text(
                  '지금은 서버와 연결이 안 돼서 친구 정보를 확인하지 못했어. 아래 내용을 모두 적어줘!',
                  style: GujeukTypography.bodyMd.copyWith(
                    color: GujeukColors.textBrand,
                  ),
                ),
              ],
              const SizedBox(height: GujeukSpacing.s32),
              Middle(fields: _fields, fieldKeys: _fieldKeys),
              const SizedBox(height: GujeukSpacing.s48),
              Bottom(
                key: _fieldKeys[SignUpField.agreement],
                onSubmit: _onSubmit,
                isSubmitting: submit.isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
