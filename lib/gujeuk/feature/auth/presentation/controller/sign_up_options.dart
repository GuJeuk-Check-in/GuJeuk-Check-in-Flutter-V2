import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/data/option_cache.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/data/repository_providers.dart';
import 'package:gujeuk_check_in_flutter_v2/gujeuk/feature/auth/domain/visit_purpose.dart';

/// 실패하면 화면에 문구와 다시 시도 버튼을 띄우므로 Riverpod의 자동 재시도는 끕니다.
Duration? _noRetry(int _, Object _) => null;

/// 카드로 보여줄 방문 목적. 모든 목적은 시간을 골라 예약합니다.
class PurposeCatalog {
  final List<VisitPurpose> purposes;

  const PurposeCatalog({required this.purposes});

  /// 이름이 [purpose]인 목적. 서버는 기관 안에서 목적 이름이 겹치지 않게 둡니다.
  VisitPurpose? find(String? purpose) =>
      purposes.where((p) => p.purpose == purpose).firstOrNull;

  /// 고른 목적이 하위 목적을 하나 더 골라야 하는지.
  bool needsSubPurpose(String? purpose) =>
      find(purpose)?.needsSubPurpose ?? false;

  /// 시간을 고를 차례인지. 목록에 있는 목적을 골랐고, 하위가 있으면 하위까지 골랐을 때입니다.
  bool needsTime(String? purpose, [SubPurpose? subPurpose]) {
    final found = find(purpose);
    if (found == null) return false;
    return !found.needsSubPurpose || subPurpose != null;
  }

  /// 본인을 뺀 동행 최대 인원. 하위 이름의 정원을 먼저 보고, 없으면 상위 이름을 봅니다.
  /// 정원이 없는 시설이면 null입니다.
  int? maxCompanions(String? purpose, [SubPurpose? subPurpose]) {
    final maxPeople = subPurpose?.maxPeople ?? find(purpose)?.maxPeople;
    return maxPeople == null ? null : maxPeople - 1;
  }

  /// 시간 조회와 예약을 보낼 단위. 목록에 없는 목적이면 null입니다.
  ReservationUnit? unitOf(String? purpose, [SubPurpose? subPurpose]) {
    final found = find(purpose);
    if (found == null) return null;
    return (
      purposeId: found.id,
      purpose: found.purpose,
      subPurposeId: found.needsSubPurpose ? subPurpose?.id : null,
    );
  }
}

/// 전체 방문 목적을 받습니다. 하위 목적이 하나도 없는 `subInclude` 목적은 카드에서 뺍니다.
/// 서버에서 못 받으면 마지막으로 저장한 목록을 쓰고, 저장본도 없으면 실패로 둡니다.
final purposeCatalogProvider = FutureProvider.autoDispose<PurposeCatalog>((
  ref,
) async {
  final purposes = await ref.watch(optionsLoaderProvider).purposes();
  return PurposeCatalog(
    purposes: [
      for (final p in purposes)
        if (p.isSelectable) p,
    ],
  );
}, retry: _noRetry);

/// 시설에서 아직 예약할 수 있는 시간(`HH:mm`).
/// 예약 단위마다 따로 두므로, 응답을 기다리는 사이 다른 시설을 골라도 늦게 온 응답이 섞이지 않습니다.
final availableTimesProvider = FutureProvider.autoDispose
    .family<Set<String>, ReservationUnit>((ref, unit) async {
      final times = await ref
          .watch(reservationRepositoryProvider)
          .fetchAvailableTimes(unit);
      return times.toSet();
    }, retry: _noRetry);

/// 거주지 모달에 띄울 동네 이름들.
final residencesProvider = FutureProvider.autoDispose<List<String>>(
  (ref) => ref.watch(optionsLoaderProvider).residences(),
  retry: _noRetry,
);
