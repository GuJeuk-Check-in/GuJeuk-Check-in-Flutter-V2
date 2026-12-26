import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/component/gujeuk_components.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/network/api_failure.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/network/server_clock.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/utils/phone_number_formatter.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/core/utils/server_date_format.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/domain/reservation_repository.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/domain/visit_purpose.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/presentation/controller/sign_up_options.dart';

/// 에러 문구를 띄우는 폼 항목. 화면 위에서 아래 순서이며, 모달에도 이 순서로 띄웁니다.
enum SignUpField {
  purpose,
  subPurpose,
  time,
  name,
  phone,
  gender,
  birth,
  residence,
  companion,
  agreement,
}

/// 회원가입 화면에서 직접 타이핑하는 칸들의 값. 제출할 때 [SignUpFormController.validate]에 넘깁니다.
typedef SignUpTexts = ({
  String name,
  String phone,
  String birthYear,
  String birthMonth,
  String birthDay,
});

/// 고른 값과 에러 문구. 타이핑하는 칸의 값은 화면의 TextEditingController가 들고 있습니다.
@immutable
class SignUpFormState {
  /// 고른 방문 목적. API와 같은 `친친마루(게임, 독서 등)` 모양입니다.
  /// 방문 기록에는 하위를 골라도 이 상위 이름만 남습니다.
  final String? purpose;

  /// 고른 목적이 하위 목적을 고르는 목적일 때 고른 하위 목적.
  final SubPurpose? subPurpose;
  final String? time;
  final GujeukGender? gender;
  final String? residence;
  final bool agreed;
  final int maleCount;
  final int femaleCount;
  final Map<SignUpField, String> errors;

  const SignUpFormState({
    this.purpose,
    this.subPurpose,
    this.time,
    this.gender,
    this.residence,
    this.agreed = false,
    this.maleCount = 0,
    this.femaleCount = 0,
    this.errors = const {},
  });

  String? errorOf(SignUpField field) => errors[field];

  /// 완료 화면에 보여줄 시설 이름. 하위를 골랐으면 `친친마루 › 게임존`처럼 함께 보여줍니다.
  String? get purposeLabel => switch ((purpose, subPurpose)) {
    (final purpose?, final sub?) => '$purpose › ${sub.name}',
    (final purpose, _) => purpose,
  };

  /// 떠 있는 에러 문구를 화면 위에서 아래 순서로 모읍니다.
  List<String> get errorMessages => [
    for (final field in SignUpField.values) ?errors[field],
  ];

  static const _keep = Object();

  /// [purpose], [subPurpose], [time], [residence]는 null로 비울 수 있어, 넘기지 않은 것과 구분하려고 [_keep]을 씁니다.
  SignUpFormState copyWith({
    Object? purpose = _keep,
    Object? subPurpose = _keep,
    Object? time = _keep,
    GujeukGender? gender,
    Object? residence = _keep,
    bool? agreed,
    int? maleCount,
    int? femaleCount,
    Map<SignUpField, String>? errors,
  }) {
    return SignUpFormState(
      purpose: identical(purpose, _keep) ? this.purpose : purpose as String?,
      subPurpose: identical(subPurpose, _keep)
          ? this.subPurpose
          : subPurpose as SubPurpose?,
      time: identical(time, _keep) ? this.time : time as String?,
      gender: gender ?? this.gender,
      residence: identical(residence, _keep)
          ? this.residence
          : residence as String?,
      agreed: agreed ?? this.agreed,
      maleCount: maleCount ?? this.maleCount,
      femaleCount: femaleCount ?? this.femaleCount,
      errors: errors ?? this.errors,
    );
  }
}

/// 회원가입·이용 예약 화면이 함께 쓰는 폼. 화면을 떠나면 비워집니다.
final signUpFormProvider =
    NotifierProvider.autoDispose<SignUpFormController, SignUpFormState>(
      SignUpFormController.new,
    );

/// 고른 값과 에러 문구를 한곳에서 관리합니다.
/// [validate]로 전체를 검사하고, 값을 다시 고치면 그 항목의 에러는 지워집니다.
class SignUpFormController extends Notifier<SignUpFormState> {
  /// 고른 시설의 예약 가능한 시간을 지켜봅니다. 시설을 바꾸면 이전 것은 닫습니다.
  ProviderSubscription<AsyncValue<Set<String>>>? _availableTimesSub;

  /// 서버와 연결이 안 되는 동안인지. 예약을 확정할 수 없어 시간 없이 접수합니다.
  bool offline = false;

  @override
  SignUpFormState build() => const SignUpFormState();

  PurposeCatalog? get _catalog => ref.read(purposeCatalogProvider).value;

  /// 시간을 골라야 하는지. 목적(하위가 있으면 하위까지)을 골랐고 온라인일 때입니다.
  bool get needsTime =>
      !offline &&
      (_catalog?.needsTime(state.purpose, state.subPurpose) ?? false);

  /// 고른 목적이 하위 목적을 하나 더 골라야 하는지. 오프라인에서도 고르게 합니다.
  bool get needsSubPurpose => _catalog?.needsSubPurpose(state.purpose) ?? false;

  /// 시간 조회와 예약을 보낼 단위. 목적을 고르지 않았거나 목록에 없으면 null입니다.
  ReservationUnit? get reservationUnit =>
      _catalog?.unitOf(state.purpose, state.subPurpose);

  /// [slots] 중 오늘 끝나는 시간이 이미 지난 칸. 화면을 띄워둔 사이에도 지나가므로 부를 때마다 다시 셉니다.
  /// 키오스크 시계가 틀려도 방문 시각과 같은 기준이 되도록 서버로 보정한 시각을 씁니다.
  Set<String> pastTimes(Iterable<String> slots) =>
      pastTimesAt(ref.read(serverClockProvider).now(), slots);

  bool _isPast(String time) => pastTimes([time]).isNotEmpty;

  /// 예약 한 칸의 길이.
  static const _slotLength = Duration(hours: 1);

  /// [now] 순간에 [slots] 중 이미 끝난 칸. 이용 중인 칸은 남은 시간만큼 쓸 수 있어 지난 칸으로 치지 않습니다. 칸은 한국 시각이라 기기 시간대와 상관없이 한국 벽시계로 비교합니다.
  static Set<String> pastTimesAt(DateTime now, Iterable<String> slots) {
    final korea = ServerDateFormat.koreaWallClock(now);
    return {
      for (final t in slots)
        if (!_todayAt(t, korea).add(_slotLength).isAfter(korea)) t,
    };
  }

  /// [korea]와 같은 날 [time]의 한국 벽시계 시각. [korea]처럼 UTC 필드에 담습니다.
  static DateTime _todayAt(String time, DateTime korea) {
    final hour = int.parse(time.substring(0, 2));
    final minute = int.parse(time.substring(3, 5));
    return DateTime.utc(korea.year, korea.month, korea.day, hour, minute);
  }

  void selectPurpose(String value) {
    if (state.purpose == value) return;
    // 시설마다 예약 상황이 다르므로 목적을 바꾸면 고른 시간은 비웁니다.
    // 정원이 더 작은 시설로 바꿨다면 고른 인원을 지우지 않고 바로 알려줍니다.
    state = state.copyWith(
      purpose: value,
      subPurpose: null,
      time: null,
      errors: _withErrors({
        SignUpField.purpose: null,
        SignUpField.subPurpose: null,
        SignUpField.time: null,
        SignUpField.companion: _companionError(
          value,
          null,
          state.maleCount + state.femaleCount,
        ),
      }),
    );
    _watchAvailableTimes();
  }

  /// 하위 목적을 고릅니다. 하위마다 예약 여부와 예약 상황이 다르므로 고른 시간은 비웁니다.
  void selectSubPurpose(SubPurpose value) {
    if (state.subPurpose == value) return;
    state = state.copyWith(
      subPurpose: value,
      time: null,
      errors: _withErrors({
        SignUpField.subPurpose: null,
        SignUpField.time: null,
        SignUpField.companion: _companionError(
          state.purpose,
          value,
          state.maleCount + state.femaleCount,
        ),
      }),
    );
    _watchAvailableTimes();
  }

  /// 예약 가능한 시간을 받았는데 고른 시간이 없으면 고른 시간을 비웁니다.
  void _watchAvailableTimes() {
    _availableTimesSub?.close();
    _availableTimesSub = null;
    final unit = reservationUnit;
    if (unit == null || !needsTime) return;
    _availableTimesSub = ref.listen(availableTimesProvider(unit), (_, next) {
      if (next.error is PurposeChangedException) return rejectChangedPurpose();
      final available = next.value;
      final time = state.time;
      if (available != null && time != null && !available.contains(time)) {
        state = state.copyWith(time: null);
      }
    });
  }

  /// 제출하는 사이 다른 친구가 고른 시간을 예약했을 때.
  /// 현황을 다시 불러오면 그 칸이 마감으로 바뀌고 고른 시간도 비워집니다.
  void rejectTakenTime() {
    state = state.copyWith(
      errors: _withErrors({SignUpField.time: '그사이 다른 친구가 예약했어요. 다른 시간을 골라주세요'}),
    );
    final unit = reservationUnit;
    if (unit != null) ref.invalidate(availableTimesProvider(unit));
  }

  /// 고른 목적이 그사이 지워졌거나 하위 목적이 새로 생겨 그대로는 예약할 수 없을 때.
  /// 목록을 다시 받고, 고른 목적과 시간을 비워 새로 고르게 합니다.
  void rejectChangedPurpose() {
    _availableTimesSub?.close();
    _availableTimesSub = null;
    state = state.copyWith(
      purpose: null,
      subPurpose: null,
      time: null,
      errors: _withErrors({
        SignUpField.purpose: '시설 정보가 바뀌었어요. 다시 골라주세요',
        SignUpField.subPurpose: null,
        SignUpField.time: null,
        SignUpField.companion: null,
      }),
    );
    ref.invalidate(purposeCatalogProvider);
  }

  /// 고른 거주지가 그사이 지워졌거나 이름이 바뀌었을 때.
  /// 목록을 다시 받고, 고른 거주지를 비워 새로 고르게 합니다.
  void rejectChangedResidence() {
    state = state.copyWith(
      residence: null,
      errors: _withErrors({SignUpField.residence: '동네 목록이 바뀌었어요. 다시 골라주세요'}),
    );
    ref.invalidate(residencesProvider);
  }

  void selectTime(String value) {
    state = state.copyWith(
      time: value,
      errors: _withErrors({SignUpField.time: null}),
    );
  }

  void selectGender(GujeukGender value) {
    state = state.copyWith(
      gender: value,
      errors: _withErrors({SignUpField.gender: null}),
    );
  }

  void selectResidence(String value) {
    state = state.copyWith(
      residence: value,
      errors: _withErrors({SignUpField.residence: null}),
    );
  }

  void setAgreed(bool value) {
    state = state.copyWith(
      agreed: value,
      errors: value ? _withErrors({SignUpField.agreement: null}) : null,
    );
  }

  void setMaleCount(int value) {
    state = state.copyWith(
      maleCount: value,
      errors: _withErrors({
        SignUpField.companion: _companionError(
          state.purpose,
          state.subPurpose,
          value + state.femaleCount,
        ),
      }),
    );
  }

  void setFemaleCount(int value) {
    state = state.copyWith(
      femaleCount: value,
      errors: _withErrors({
        SignUpField.companion: _companionError(
          state.purpose,
          state.subPurpose,
          state.maleCount + value,
        ),
      }),
    );
  }

  /// 타이핑하는 칸을 고쳤을 때. 에러가 떠 있을 때만 지우고 다시 그려,
  /// 타이핑마다 폼 전체가 다시 그려지지 않게 합니다.
  void clearError(SignUpField field) {
    if (!state.errors.containsKey(field)) return;
    state = state.copyWith(errors: _withErrors({field: null}));
  }

  /// 모든 항목을 검사해 에러 문구를 채웁니다. 전부 통과하면 true.
  /// 예약 없이 접수할 때는 [checkTime]을 false로 넘겨 시간을 보지 않습니다.
  bool validate(SignUpTexts texts, {bool checkTime = true}) {
    final s = state;
    return _applyErrors({
      ..._visitErrors(checkTime: checkTime),
      if (texts.name.trim().isEmpty) SignUpField.name: '이름을 적어주세요',
      SignUpField.phone: ?_phoneError(texts.phone),
      if (s.gender == null) SignUpField.gender: '성별을 골라주세요',
      SignUpField.birth: ?_birthError(texts),
      if (s.residence == null) SignUpField.residence: '사는 동네를 골라주세요',
      if (!s.agreed) SignUpField.agreement: '개인정보 수집 및 이용에 동의해주세요',
    });
  }

  /// 이용 예약 화면용 검사. 개인정보 칸이 없으므로 목적·시간·인원만 봅니다.
  /// [checkTime]은 [validate]와 같습니다.
  bool validateReservation({bool checkTime = true}) =>
      _applyErrors(_visitErrors(checkTime: checkTime));

  /// 다른 칸은 모두 통과했는데 서버와 연결이 안 돼 시간만 못 고른 상태인지.
  bool get canOfferVisitOnly =>
      state.errors.length == 1 &&
      state.errors.containsKey(SignUpField.time) &&
      _timesUnreachable;

  /// 고른 시설의 예약 가능한 시간. 아직 불러오지 않았으면 null입니다.
  AsyncValue<Set<String>>? get _availableTimes {
    final unit = reservationUnit;
    if (unit == null || !needsTime) return null;
    return ref.read(availableTimesProvider(unit));
  }

  /// 서버나 네트워크 문제로 예약 가능한 시간을 못 불러왔는지.
  bool get _timesUnreachable {
    final available = _availableTimes;
    final error = available?.error;
    return error != null && !available!.isLoading && isRetryableFailure(error);
  }

  /// 시간을 불러왔지만 모두 예약됐거나 지나서 고를 칸이 없는지.
  bool get _noTimesLeft {
    final available = _availableTimes;
    final times = available?.value;
    if (times == null || available!.isLoading || available.hasError) {
      return false;
    }
    return pastTimes(times).length == times.length;
  }

  bool _applyErrors(Map<SignUpField, String> errors) {
    // 고른 뒤 폼을 쓰는 사이 끝나는 시간이 지났다면 고른 시간을 비웁니다.
    final time = state.time;
    final passed = time != null && _isPast(time);
    state = state.copyWith(time: passed ? null : time, errors: errors);
    return errors.isEmpty;
  }

  /// 목적·시간·인원 검사. 두 화면 모두 씁니다.
  Map<SignUpField, String> _visitErrors({required bool checkTime}) {
    final s = state;
    return {
      if (s.purpose == null) SignUpField.purpose: '무엇을 하러 왔는지 골라주세요',
      if (needsSubPurpose && s.subPurpose == null)
        SignUpField.subPurpose: '자세히 무엇을 할지 골라주세요',
      if (checkTime) SignUpField.time: ?_timeError(),
      SignUpField.companion: ?_companionError(
        s.purpose,
        s.subPurpose,
        s.maleCount + s.femaleCount,
      ),
    };
  }

  /// 시간 칸은 목적을 고른 뒤 온라인일 때만 보이므로 그때만 검사합니다.
  String? _timeError() {
    if (!needsTime) return null;
    final time = state.time;
    if (time != null && !_isPast(time)) return null;
    // 고를 칸이 없는데 시간을 고르라고 하지 않게 이유를 먼저 알려줍니다.
    if (_timesUnreachable) return '지금은 서버와 연결이 안 돼서 시간을 고를 수 없어요';
    if (_noTimesLeft) return '오늘은 예약할 수 있는 시간이 없어요. 다른 시설을 골라주세요';
    return time == null ? '몇 시에 이용할지 골라주세요' : '이미 지난 시간이에요. 다른 시간을 골라주세요';
  }

  String? _companionError(
    String? purpose,
    SubPurpose? subPurpose,
    int companions,
  ) {
    final max = _catalog?.maxCompanions(purpose, subPurpose);
    if (max == null || companions <= max) return null;
    return '이 시설은 본인 포함 최대 ${max + 1}명까지 쓸 수 있어요';
  }

  static String? _phoneError(String text) {
    if (PhoneNumberFormatter.digitsOf(text).isEmpty) return '전화번호를 적어주세요';
    if (!PhoneNumberFormatter.isValid(text)) return '전화번호를 다시 확인해주세요';
    return null;
  }

  /// 생년월일. [validate]를 통과한 값에만 씁니다.
  static DateTime birthDateOf(SignUpTexts texts) => DateTime(
    int.parse(texts.birthYear),
    int.parse(texts.birthMonth),
    int.parse(texts.birthDay),
  );

  static String? _birthError(SignUpTexts texts) {
    final (:birthYear, :birthMonth, :birthDay, name: _, phone: _) = texts;
    if (birthYear.isEmpty || birthMonth.isEmpty || birthDay.isEmpty) {
      return '생년월일을 적어주세요';
    }

    final year = int.parse(birthYear);
    final month = int.parse(birthMonth);
    final day = int.parse(birthDay);
    // DateTime은 2월 30일을 3월 2일로 넘겨버리므로, 만든 뒤 값이 그대로인지 봅니다.
    final birth = DateTime(year, month, day);
    final isRealDate =
        birth.year == year && birth.month == month && birth.day == day;
    if (year < 1900 || !isRealDate || birth.isAfter(DateTime.now())) {
      return '생년월일을 다시 확인해주세요';
    }
    return null;
  }

  /// 지금 에러에 [changes]를 덮어씁니다. 값이 null이면 그 항목의 에러를 지웁니다.
  Map<SignUpField, String> _withErrors(Map<SignUpField, String?> changes) {
    final errors = {...state.errors};
    for (final MapEntry(:key, :value) in changes.entries) {
      if (value == null) {
        errors.remove(key);
      } else {
        errors[key] = value;
      }
    }
    return errors;
  }
}
