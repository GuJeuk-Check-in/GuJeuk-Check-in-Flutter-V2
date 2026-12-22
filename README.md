# 구즉 체크인 (GuJeuk Check-in Flutter V2)

구즉 청소년문화의집을 찾은 청소년이 직접 회원가입하고 시설을 예약하는 키오스크 앱입니다.
세로로 세운 1080×1920 Android 태블릿에서 전체 화면으로 동작합니다.

## 주요 기능

### 방문 접수와 시설 예약

- **이름으로 방문자 확인**: 이름을 조회해 다시 온 친구는 예약 화면으로, 처음 온 친구는 회원가입 화면으로 안내합니다.
- **회원가입과 예약을 한 번에**: 처음 온 친구는 이름, 전화번호, 성별, 생년월일, 거주지를 적으면서 시설도 함께 예약합니다.
- **방문 목적과 하위 목적 선택**: 서버에서 받은 목적을 카드로 보여 주고, 하위 목적이 있으면 하나 더 고르게 합니다.
- **예약 시간 선택**: 예약할 수 있는 시간만 보여 주고, 이미 지난 시간은 고를 수 없게 막습니다.
- **동행 인원과 정원 확인**: 남녀 동행 인원을 받고, 시설 이름에 적힌 정원(`최대 4명`)을 넘으면 알려 줍니다.
- **동명이인 처리**: 같은 이름의 회원이 있으면 예약 문자를 받을 전화번호를 추가로 받습니다.

### 서버 장애 대응

- **오프라인 접수**: 서버에 연결할 수 없으면 예약 시간 없이 방문 정보를 받아 기기에 암호화해 저장합니다.
- **자동 재전송**: 서버가 복구되면 저장한 접수를 오래된 순서로 보냅니다. 접수마다 고유 ID가 있어 다시 보내도 중복되지 않습니다.
- **목록 캐시**: 방문 목적과 거주지를 미리 저장해 두어 장애 중에도 고를 수 있습니다.
- **시각 보정**: 태블릿 시계가 틀려도 서버 응답의 시각을 기준으로 방문 시각을 기록합니다.

> 예약은 서버에 연결되어 있을 때만 할 수 있습니다.

### 공용 키오스크 운영

- **자동 초기화**: 완료 화면은 20초 뒤, 그 밖의 화면은 5분 동안 입력이 없으면 처음 화면으로 돌아가 개인정보가 남지 않게 합니다.
- **보관 기간 제한**: 전송하지 못한 접수는 7일이 지나면 정리합니다.
- **원격 업데이트**: Shorebird로 APK를 다시 설치하지 않고 Dart 코드 수정 사항을 배포합니다. 첫 화면에서 앱 버전과 패치 번호를 확인할 수 있습니다.

### 화면 흐름

```mermaid
flowchart TD
    Home[처음 화면] -->|서버 정상| Check[이름 확인]
    Home -->|서버 장애| Offline[회원가입 · 오프라인]
    Check -->|다시 온 친구| Reservation[시설 예약]
    Check -->|처음 온 친구| SignUp[회원가입 + 시설 예약]
    Check -->|연결 실패| Offline
    Reservation --> Done[완료 화면]
    SignUp --> Done
    Offline -->|기기에 저장| Done
    Done -->|버튼 또는 20초| Home
```

## 코드 아키텍처

기능별로 폴더를 나누고(Feature-first), 각 기능을 `presentation`, `domain`, `data` 세 계층으로 구성합니다.

```text
lib/
├── main.dart                  # 화면 방향, 환경 변수, 시각 보정 등 초기 설정
└── gujeuk/
    ├── gujeuk_app.dart        # 앱 루트, 유휴 시간 초기화, 재전송 시작
    ├── core/
    │   ├── component/         # 버튼, 입력창, 다이얼로그 등 공통 위젯
    │   ├── network/           # Dio 설정, 실패 분류, 서버 시각 보정
    │   ├── storage/           # Hive 초기화
    │   ├── theme/             # 색상, 글꼴, 간격, 그림자 등 디자인 토큰
    │   └── utils/             # 전화번호, 날짜, 시간 형식 변환
    └── feature/
        ├── info_check/        # 처음 화면, 이름 확인
        └── auth/              # 회원가입, 시설 예약, 오프라인 접수
            ├── presentation/  # view, widgets, controller
            ├── domain/        # 모델, repository 인터페이스
            └── data/          # repository 구현, 캐시, 재전송
```

| 계층 | 역할 |
| --- | --- |
| `presentation` | 화면을 그리고 입력을 받습니다. Riverpod 컨트롤러가 상태와 제출 흐름을 관리하고, 화면 이동과 다이얼로그는 화면이 맡습니다. |
| `domain` | 모델, repository 인터페이스, 도메인 예외를 정의합니다. |
| `data` | API 호출과 로컬 저장을 구현하고, 서버 응답을 모델과 도메인 예외로 바꿉니다. |

```mermaid
flowchart LR
    View[View / Widget] --> Controller[Controller]
    Controller --> Interface[Repository 인터페이스]
    Remote[Remote Repository] -. 구현 .-> Interface
    Local[Local Repository] -. 구현 .-> Interface
    Remote --> API[(서버 API)]
    Local --> Hive[(암호화 Hive)]
```

- **의존성 주입**: 구현체는 각 기능의 `data/repository_providers.dart`에서 Riverpod Provider로 연결합니다.
- **결과 처리**: 이름 확인과 제출 결과를 `sealed class`로 나타내 화면이 결과별로 처리합니다.
- **화면 이동**: Flutter 기본 `Navigator`를 사용합니다.

### 오프라인 접수 재전송

전송할 접수를 기기에 먼저 저장하고 나중에 보내는 Outbox 패턴을 사용합니다.

1. `CheckInSubmitter`가 접수에 `clientRecordId`(UUID)를 붙여 암호화 Hive 박스에 저장합니다. 암호화 키는 `flutter_secure_storage`에 따로 보관합니다.
2. `OutboxSyncController`가 서버 상태를 정상일 때 60초, 장애일 때 5초 간격으로 확인합니다.
3. 서버가 준비되면 `OutboxSyncService`가 접수를 보내고, 성공한 접수를 기기에서 지웁니다.
4. 일시적인 실패는 대기 시간을 30초부터 최대 10분까지 늘려 가며 다시 보냅니다. 서버가 내용을 거절한 접수는 더 보내지 않고 보관 기간까지만 둡니다.

## 기술 스택

| 분류 | 기술 | 용도 |
| --- | --- | --- |
| 프레임워크 | Flutter, Dart 3.13 | Android 키오스크 앱 |
| 상태 관리 · DI | Riverpod 3 | 화면 상태, 비동기 데이터, 의존성 주입 |
| 네트워크 | Dio | REST API 통신 |
| 로컬 저장소 | Hive CE | 오프라인 접수, 목록 캐시, 시각 보정값 |
| 보안 저장소 | flutter_secure_storage | 접수 암호화 키 보관 |
| 환경 변수 | flutter_dotenv | 서버 주소 설정 |
| UI | flutter_svg, Pretendard, Jua | 아이콘, 글꼴 |
| 코드 푸시 | Shorebird | 설치된 앱에 패치 배포 |
| CI/CD | Codemagic | PR 정적 분석과 빌드, 릴리스 |
| 코드 리뷰 | CodeRabbit | PR 자동 리뷰 |
| UI 테스트 | Maestro | 주요 화면 흐름 확인 |

## 시작하기

Dart 3.13.4 이상이 포함된 Flutter와 JDK 17이 필요합니다.

1. 환경 변수 파일을 만들고 `API_BASE_URL`에 서버 주소를 적습니다.

   ```bash
   cp .env.gujeuk.example .env.gujeuk
   ```

2. 패키지를 받습니다.

   ```bash
   flutter pub get
   ```

3. Android 태블릿이나 에뮬레이터에서 실행합니다.

   ```bash
   flutter run
   ```
