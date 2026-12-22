/// `subInclude` 목적 아래의 하위 목적. 상위가 다르면 이름이 겹칠 수 있어 [id]로 구분합니다.
class SubPurpose {
  final int id;
  final String name;

  const SubPurpose({required this.id, required this.name});

  /// 이름에 적힌 정원(`최대 4명`). 없으면 null입니다.
  int? get maxPeople => maxPeopleIn(name);

  Map<String, Object> toJson() => {'subPurposeId': id, 'subPurpose': name};

  factory SubPurpose.fromJson(Map<String, dynamic> json) {
    return SubPurpose(
      id: json['subPurposeId'] as int,
      name: json['subPurpose'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SubPurpose && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// 예약 시간 조회와 예약을 보내는 단위. 하위를 고르지 않았으면 [subPurposeId]가 null입니다.
/// [purpose]는 예전 서버가 이름으로만 찾을 때를 위해 함께 보냅니다.
typedef ReservationUnit = ({int purposeId, String purpose, int? subPurposeId});

final _maxPeoplePattern = RegExp(r'최대\s*(\d+)명');

/// 이름에 적힌 정원(`최대 4명`). API에 인원 필드가 없어 이름에서 읽습니다.
int? maxPeopleIn(String name) {
  final match = _maxPeoplePattern.firstMatch(name);
  return match == null ? null : int.parse(match.group(1)!);
}

/// 방문 목적. 모든 목적은 시간을 골라 예약합니다.
/// 하위 목적이 있으면([subInclude]) 하위를 하나 더 고르고, 예약도 하위 단위로 합니다.
class VisitPurpose {
  final int id;
  final String purpose;

  /// 하위 목적을 하나 더 골라야 하는지. 서버의 `subInclude`입니다.
  final bool subInclude;

  /// [subInclude]일 때 고를 하위 목적. 서버 순서 그대로입니다.
  final List<SubPurpose> subPurposes;

  const VisitPurpose({
    required this.id,
    required this.purpose,
    this.subInclude = false,
    this.subPurposes = const [],
  });

  /// 이름에 적힌 정원(`최대 4명`). 적혀 있지 않으면 null이고, 인원 제한이 없다고 봅니다.
  int? get maxPeople => maxPeopleIn(purpose);

  /// 카드로 골라도 되는지. 하위가 하나도 없는 `subInclude` 목적은 예약할 단위가 없어 고를 수 없습니다.
  bool get isSelectable => !subInclude || subPurposes.isNotEmpty;

  /// 고른 뒤 하위 목적을 하나 더 골라야 하는지.
  bool get needsSubPurpose => subInclude;

  Map<String, Object> toJson() => {
    'id': id,
    'purpose': purpose,
    'subInclude': subInclude,
    'subPurposes': [for (final sub in subPurposes) sub.toJson()],
  };

  /// 기기에 저장해 둔 목록을 읽습니다.
  factory VisitPurpose.fromJson(Map<String, dynamic> json) {
    return VisitPurpose(
      id: json['id'] as int,
      purpose: json['purpose'] as String,
      subInclude: json['subInclude'] as bool,
      subPurposes: [
        for (final sub in json['subPurposes'] as List<dynamic>? ?? const [])
          SubPurpose.fromJson(sub as Map<String, dynamic>),
      ],
    );
  }
}
