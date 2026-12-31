// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get adminNewAccountStorageDefault => '새 개인 계정의 기본 저장 위치';

  @override
  String get adminNewAccountStorageGuide => '저장 후 새로 생성하는 개인 계정에만 적용됩니다. 기존 계정, 이미 선택한 저장 위치 및 업체 계정은 변경되지 않습니다.';

  @override
  String get newAccountStorageGuide => '사용자 메뉴의 데이터 저장 위치에서 클라우드에서 기기로 옮기려면 ‘이 기기’를, 다시 옮기려면 ‘클라우드’를 선택하고 확인하세요. 이전에는 연결이 필요하며 대상 요금제와 한도가 적용됩니다. 기기 데이터는 자동 동기화되지 않습니다.';

  @override
  String get offlineModeLabel => '오프라인';

  @override
  String get offlineImageUnavailable => '이 사진은 오프라인에서 볼 수 없습니다.';

  @override
  String get offlineCopyAddress => '주소 복사';

  @override
  String get offlineCopyLink => '링크 복사';

  @override
  String get offlineReferenceCopied => '클립보드에 복사했습니다';

  @override
  String get eventReferenceCopied => '복사됨';

  @override
  String get offlineUseDevice => '이 기기에서 오프라인으로 사용';

  @override
  String get offlineSetPin => '오프라인 PIN 설정 또는 재설정';

  @override
  String get offlineSetupHint => '숫자 8~12자리 PIN을 설정하세요. 오프라인 권한은 최대 7일이며 유료 플랜 만료일을 넘지 않습니다.';

  @override
  String get offlinePin => '오프라인 PIN';

  @override
  String get offlineConfirmPin => '오프라인 PIN 확인';

  @override
  String get offlineUnlockFailed => 'PIN이 일치하지 않거나, 일시적으로 잠겼거나, 오프라인 권한이 만료되었습니다.';

  @override
  String get offlinePinSaved => '이 기기에 오프라인 PIN을 저장했습니다. 로그아웃하거나 저장 위치를 바꿔도 PIN은 유지됩니다. 오프라인 잠금 해제는 이 기기 저장 및 유효한 오프라인 권한이 필요합니다.';

  @override
  String get offlineNoEligibleAccounts => '현재 오프라인으로 잠금을 해제할 수 있는 계정이 없습니다.';

  @override
  String get offlinePinSetupDirections => 'PIN을 설정하거나 재설정하려면 먼저 같은 앱 또는 브라우저에서 온라인으로 로그인하세요. ‘사용자 메뉴 → 저장 위치’에서 ‘이 기기’를 선택한 뒤 ‘오프라인 PIN 설정 또는 재설정’을 누르세요.';

  @override
  String get offlineLockSwitch => '잠그고 계정 전환';

  @override
  String get offlineOnlineSwitch => '로그인 화면으로 돌아가기(오프라인 권한 유지)';

  @override
  String get offlineWorkspaceHint => '오프라인 모드입니다. 변경 사항은 이 기기에만 저장됩니다.';

  @override
  String get offlineReconnectHint => '인터넷에 다시 연결되면 계정 비밀번호로 로그인하세요.';

  @override
  String get offlineSetupFailed => '오프라인 PIN을 저장하지 못했습니다. 계정, 연결 상태 및 로컬 플랜을 확인하세요.';

  @override
  String get offlineInvalidValue => '유효한 값을 입력하세요.';

  @override
  String get subscriptionLocalFreeName => '기기 저장 무료 요금제';

  @override
  String get subscriptionLocalFreeFeature => '기기 데이터를 무료로 추가하거나 수정할 수 있으며, 다른 기기로 자동 동기화되지는 않습니다.';

  @override
  String get registrationStorageExplanation => '새 개인 계정의 기본 저장 위치는 관리자가 설정합니다. 로그인한 후 ‘설정 → 데이터 저장 위치’에서 확인하거나 변경할 수 있습니다.';

  @override
  String get homeUnfinishedPastSchedules => '지난 3일간의 미완료 일정';

  @override
  String get stockRunSelectedDate => '선택한 날짜 처리';

  @override
  String get stockRunSelectedDateHint => '선택한 날짜만 처리하며 다른 날짜의 데이터는 삭제하지 않습니다.';

  @override
  String get noMoreData => '더 이상 데이터가 없습니다';

  @override
  String get ledgerDeclineShare => '보기 취소';

  @override
  String get ledgerDeclineShareExplanation => '이 공유 계정을 더 이상 볼 수 없습니다. 원래 계정 데이터는 삭제되지 않습니다.';

  @override
  String get ledgerDeclineShareConfirm => '이 공유 계정의 보기를 취소하시겠어요?';

  @override
  String get ledgerStopSharing => '공유 중지';

  @override
  String get ledgerStopSharingConfirm => '이 계정의 공유를 중지하시겠어요?';

  @override
  String get ledgerAllowProposalsConfirm => '이 사용자에게 변경 제안 제출을 허용하시겠어요?';

  @override
  String get ledgerStopProposalsConfirm => '변경 제안 접수를 중지하시겠어요? 검토 대기 중인 제안은 거절됩니다.';

  @override
  String get ledgerAllowImageChanges => '이미지 변경 허용';

  @override
  String get ledgerStopImageChanges => '이미지 변경 권한 중지';

  @override
  String get ledgerAllowImageChangesConfirm => '상대방이 승인 없이 계정 이미지를 직접 변경하도록 허용하시겠어요?';

  @override
  String get ledgerStopImageChangesConfirm => '상대방의 이미지 변경 권한을 중지하시겠어요?';

  @override
  String get sharedLedgerStatisticsUnavailable => '공유 계정 통계가 아직 설정되지 않았습니다. 관리자에게 문의하세요.';

  @override
  String get sharedLedgerStatisticsLoadFailed => '공유 계정 통계를 불러올 수 없습니다.';

  @override
  String get adminReactivateAccount => '계정 복원';

  @override
  String get adminAccountReactivated => '계정이 복원되었습니다. 다시 로그인할 수 있습니다.';

  @override
  String get adminAccountReactivationPurgeStarted => '영구 삭제가 시작되어 계정을 복원할 수 없습니다.';

  @override
  String get previewAccountImage => '계정 이미지 미리보기';

  @override
  String get accountImageMissing => '아직 표지 사진이 없어요.';

  @override
  String get accountImageReadFailed => '이 표지 사진을 불러오지 못했어요.';

  @override
  String get accountImageChangeFailed => '표지를 변경하지 못했어요. 이전 사진은 그대로예요.';

  @override
  String get ledgerSharedAccount => '공유 계정';

  @override
  String get accountPurgeMoreFiles => '파일 일부를 삭제했습니다. 계정은 비활성 상태입니다. 삭제를 다시 실행하여 계속하세요.';

  @override
  String get accountPurgeInProgress => '삭제를 처리 중입니다. 잠시 후 다시 시도하세요.';

  @override
  String get adminDisableAccount => '계정 비활성화';

  @override
  String get adminDisabledAccounts => '비활성화된 계정';

  @override
  String get accountDisabled => '이 계정은 사용할 수 없습니다.';

  @override
  String get ledgerSubmitProposal => '변경 제안 제출';

  @override
  String get ledgerProposalSent => '제안을 보냈습니다. 공유자의 검토를 기다리는 중입니다.';

  @override
  String get ledgerStopProposals => '변경 제안 받기 중지';

  @override
  String get ledgerApproveProposal => '제안 승인';

  @override
  String get ledgerRejectProposal => '제안 거절';

  @override
  String get ledgerShareAccount => '계정 공유';

  @override
  String get ledgerSharedWithMe => '나에게 공유된 계정';

  @override
  String get ledgerAllowProposals => '변경 제안 허용';

  @override
  String get ledgerPendingProposals => '검토 대기 제안';

  @override
  String get adminSpecialAuthorization => '특별 권한 추가';

  @override
  String get adminSpecialAuthorizationFee => '요금(대만 달러, 0은 무료)';

  @override
  String get viewFeedbackScreenshots => '스크린샷 보기';

  @override
  String get noFeedbackScreenshots => '첨부된 스크린샷이 없습니다';

  @override
  String get refreshList => '목록 새로고침';

  @override
  String get cloudDeleteUnconfirmedLocalCopyKept => '클라우드 정리 결과를 확인할 수 없어 기기 사본을 보관했습니다. 전송을 반복하지 말고 새로고침한 후 관리자에게 결과 확인을 요청하세요.';

  @override
  String get cloudZeroHistoryTransferWarning => '클라우드 요금제는 개별 답변을 보관하지 않습니다. 해당 기록은 전송에서 제외되며 전송 성공 후 기기 사본이 삭제됩니다. 게임 점수와 진행 상황은 전송됩니다.';

  @override
  String cloudHistoryOmitted(int count) {
    return '클라우드로 이동했습니다. 요금제에 따라 개별 답변 $count개를 제외했습니다.';
  }

  @override
  String get billingCycle => '결제 주기';

  @override
  String get billingMonthly => '월 결제';

  @override
  String get billingQuarterly => '분기 결제';

  @override
  String billingMonthlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '월 NT\$$priceString';
  }

  @override
  String get billingPeriodPrice => '결제 주기당 요금 (TWD)';

  @override
  String get cloudAnswerRetention => '클라우드 답변 기록 보관 일수 (0 = 보관 안 함)';

  @override
  String get answerHistoryNotRetained => '클라우드 답변 기록을 보관하지 않습니다';

  @override
  String get coreQuotaExplanation => '일정, 가계부 내역, 포인트 내역, 추억의 한도는 각각 별도로 계산됩니다.';

  @override
  String get coreQuotaWithoutPoints => '일정, 가계부 내역, 추억의 한도는 각각 별도로 계산됩니다.';

  @override
  String get localImagesDeviceOnly => '기기 이미지는 기기 저장 공간을 사용하며 클라우드 이미지 용량은 포함되지 않습니다.';

  @override
  String get cloudSubmissionExplanation => '기기에 저장하도록 설정해도 활동과 장소는 클라우드에 제출됩니다. 제출 한도는 클라우드 요금제에 따라 정해지며, 만료되지 않은 제출만 집계됩니다.';

  @override
  String get cloudPlanSubmissionQuotaExplanation => '활동과 장소는 제출 한도를 각각 적용하며, 만료되지 않은 제출만 집계됩니다.';

  @override
  String get localFreeCloudSubmissionExplanation => '다른 유효한 클라우드 이용 권한이 없으면 적용 가능한 클라우드 무료 요금제의 한도를 따릅니다.';

  @override
  String get activeEventSubmissions => '만료되지 않은 활동 게시물';

  @override
  String get activePlaceSubmissions => '만료되지 않은 장소 게시물';

  @override
  String get subscriptionConfigurationMissing => '적용 가능한 한도가 설정되지 않았습니다. 읽기만 가능하며 추가, 수정 및 삭제할 수 없습니다. 관리자에게 문의하세요.';

  @override
  String get recordInputInvalid => '설명과 0보다 큰 값을 입력하세요.';

  @override
  String get recordTextInvalid => '형식이 올바르지 않습니다. 설명, + 또는 -, 0이 아닌 값(소수점 이하 최대 4자리)을 입력해 주세요. 예: 점심-120; 급여+30000. 아직 저장되지 않았습니다.';

  @override
  String get pointRecordTextInvalid => '형식이 올바르지 않습니다. 0이 아닌 정수를 입력해 주세요. 예: 운동+10; 지각-2. 각 항목을 확인해 주세요. 아직 저장되지 않았습니다.';

  @override
  String get localSubscriptionRequiredForChanges => '기기 요금제가 비활성 상태입니다. 조회와 삭제만 가능합니다. 구독 후 관리자에게 활성화를 요청해 주세요.';

  @override
  String get quotaNotLimited => '제한 없음';

  @override
  String get subscriptionLocalPaidExpiryFallback => '유료 요금제가 끝나도 적용 가능한 기기 저장 무료 요금제가 있으면 해당 요금제로 기기 데이터를 추가하거나 수정할 수 있습니다.';

  @override
  String get subscriptionCurrentLocalInactive => '현재 저장 위치: 이 기기(기기 요금제 미구독)';

  @override
  String get subscriptionCurrentLocalPromotion => '현재 저장 위치: 이 기기(프로모션 기간 이용)';

  @override
  String get dataStorageLocalPromotionNoSubscription => '프로모션 기간에는 임시로 사용할 수 있습니다. 기기 요금제 미구독 시 종료 후에는 조회와 삭제만 가능합니다.';

  @override
  String get accountNoLongerAvailable => '계정이 삭제되었거나 로그인 세션이 만료되었습니다. 다시 로그인해 주세요.';

  @override
  String get accessDenied => '접근 권한이 없습니다';

  @override
  String get activityName => '이벤트 이름';

  @override
  String get add => '추가';

  @override
  String get ageMax => '최대 연령';

  @override
  String get ageMin => '최소 연령';

  @override
  String get ai => 'AI 도우미';

  @override
  String get alarmUpdateFailed => '알림을 설정하지 못했습니다. 잠시 후 다시 시도해 주세요';

  @override
  String get alarmSettingsSavedDeviceNotUpdated => '알림 설정은 저장했지만 이 기기의 알림을 업데이트하지 못했습니다.';

  @override
  String get alarmDialogTitle => '일정 알림 설정';

  @override
  String get alarmNoReminder => '알림 없음';

  @override
  String get alarmRetryDeviceUpdate => '기기 알림 다시 시도';

  @override
  String get allCities => '모든 도시';

  @override
  String get alreadyStarted => '이미 시작됨';

  @override
  String get amountLabel => '값';

  @override
  String get answerExample => '정답 예시';

  @override
  String get answerHere => '여기에 답변';

  @override
  String get answerOptions => '답안 선택지';

  @override
  String get answerOptionsHint => '선택지는 쉼표로 구분하세요';

  @override
  String get appTitle => '생활 내비게이션';

  @override
  String get askAdministrator => '관리자에게 요청';

  @override
  String get askAdministratorDescription => '이메일 앱에서 요청을 보내면 관리자가 처리 후 답장합니다.';

  @override
  String get back => '뒤로';

  @override
  String get blocklyEditor => 'Blockly 편집기';

  @override
  String get scratchToolbox => '블록 도구상자';

  @override
  String get scratchDraft => '명령 초안';

  @override
  String get scratchTryRun => '시험 실행';

  @override
  String get scratchBackToBoard => '보드로 돌아가기';

  @override
  String get scratchClearDraft => '초안 비우기';

  @override
  String get scratchClearConfirmation => '배치한 명령을 지울까요? 보드와 점수는 그대로 유지됩니다.';

  @override
  String get scratchPreparing => '명령 준비 중…';

  @override
  String get scratchRunning => '실행 중…';

  @override
  String get scratchRunFailed => '명령을 실행할 수 없어요. 초안은 그대로입니다.';

  @override
  String get cancel => '취소';

  @override
  String get cancelAlarm => '알람 취소';

  @override
  String get captureScreen => '화면 캡처';

  @override
  String get categoryLabel => '분류';

  @override
  String get check => '확인';

  @override
  String get checkPath => '경로 확인';

  @override
  String get choosePhoto => '사진 선택';

  @override
  String get clear => '초기화';

  @override
  String get clickHereToSeeMore => '더 보기 클릭';

  @override
  String get close => '닫기';

  @override
  String get maximizeWindow => '창 최대화';

  @override
  String get restoreWindow => '창 복원';

  @override
  String get resizeWindow => '드래그하여 창 크기 조정';

  @override
  String get expandSection => '펼치기';

  @override
  String get collapseSection => '접기';

  @override
  String get addAccountingDetail => '가계부 내역 추가';

  @override
  String get addPointDetail => '포인트 내역 추가';

  @override
  String get completeAndReview => '완료 및 돌아보기';

  @override
  String get confirm => '확인';

  @override
  String get confirmDelete => '정말 삭제하시겠습니까?';

  @override
  String congratulationsScore(num score) {
    return '축하합니다! 점수: $score';
  }

  @override
  String get continueLabel => '계속';

  @override
  String continueLevel(int level) {
    return '$level단계 계속하기';
  }

  @override
  String get correctAnswer => '정답';

  @override
  String get gameAnswerCorrect => '정답이에요!';

  @override
  String get gameAnswerIncorrect => '다시 살펴봐요';

  @override
  String gameAnswerSelected(String answer) {
    return '내 답: $answer';
  }

  @override
  String get coverPhotoOptional => '표지 사진(선택)';

  @override
  String get create => '만들기';

  @override
  String get dataCleanupAction => '초과 또는 전체 데이터 확인 및 정리';

  @override
  String get dataCleanupByDate => '날짜로 개인 데이터 정리';

  @override
  String get dataCleanupChooseModules => '정리할 모듈 선택';

  @override
  String get dataCleanupRemindersFailed => '이 기기에서 일부 알림을 취소하지 못했습니다.';

  @override
  String get ledgerCurrencySaveFailed => '계정의 기본 통화를 변경할 수 없습니다.';

  @override
  String get ledgerCurrencyRefreshFailed => '기본 통화는 저장됐지만 계정 요약을 새로 고치지 못했습니다.';

  @override
  String get ledgerIdentityRefreshFailed => '계좌는 저장됐지만 목록을 새로 고치지 못했습니다. 다시 불러와 주세요.';

  @override
  String get ledgerAccountCurrencyHistory => '기본 통화를 변경해도 기존 내역의 금액과 통화는 그대로예요.';

  @override
  String get dataCleanupRefreshFailed => '데이터를 삭제했지만 관련 화면을 새로 고치지 못했습니다.';

  @override
  String get ledgerAccountCreated => '계정이 생성되었습니다';

  @override
  String get dataCleanupGameHistory => '게임 기록';

  @override
  String get dataCleanupGameProgressWarning => '게임 기록을 삭제하면 레벨 진행에 영향을 줄 수 있습니다.';

  @override
  String get dataCleanupDateNothing => '선택한 날짜에 해당하는 데이터가 없습니다.';

  @override
  String get dataCleanupBeforeDate => '기준일(당일 제외)';

  @override
  String get dataCleanupPreviewFailed => '미리보기를 불러오지 못했습니다. 삭제된 데이터는 없습니다.';

  @override
  String get dataCleanupRecordsRemoved => '줄어드는 기록 수';

  @override
  String get dataCleanupMonthlyRollups => '생성 또는 갱신할 월별 합계';

  @override
  String get dataCleanupMonthlyRollupHint => '장부 정리 시 계정 및 통화별 월간 순액만 보존됩니다.';

  @override
  String get dataCleanupCutoffExcluded => '기준일 이전의 데이터만 처리합니다.';

  @override
  String get dataCleanupIrreversible => '삭제한 데이터는 복구할 수 없습니다.';

  @override
  String dataCleanupDateDone(int reclaimed, int monthly) {
    return '데이터 $reclaimed건을 줄이고 월간 합계 $monthly건을 보존하거나 갱신했습니다.';
  }

  @override
  String get dataCleanupDateChanged => '데이터가 변경되었습니다. 다시 미리 보기를 확인하세요.';

  @override
  String get dataCleanupDateUnavailable => '클라우드 날짜 정리는 아직 사용할 수 없습니다.';

  @override
  String get dataCleanupAll => '전체 삭제';

  @override
  String get dataCleanupAllConfirm => '선택한 저장소의 모든 개인 데이터를 삭제할까요? 복구할 수 없습니다.';

  @override
  String get dataCleanupConfirmTitle => '삭제 확인';

  @override
  String get dataCleanupExcess => '초과분 삭제';

  @override
  String get dataCleanupExcessConfirm => '현재 한도를 초과한 데이터만 삭제할까요? 복구할 수 없습니다.';

  @override
  String get dataCleanupFailed => '데이터 정리에 실패했습니다';

  @override
  String get dataCleanupNoOverage => '현재 한도를 초과한 클라우드 데이터가 없습니다.';

  @override
  String get dataCleanupSuccess => '데이터 정리가 완료되었습니다';

  @override
  String get dataCleanupTargetEmail => '사용자 Email (비워두면 본인)';

  @override
  String get dataCleanupTitle => '데이터 정리';

  @override
  String get dataClearLocalAction => '기기 데이터 삭제';

  @override
  String get dataClearLocalConfirm => '이 기기의 모든 개인 데이터를 영구 삭제하며 복구할 수 없습니다. 삭제 후 클라우드 전환을 다시 시도할 수 있습니다. 계속할까요?';

  @override
  String get dataClearLocalFailed => '기기 데이터를 삭제하지 못했습니다. 잠시 후 다시 시도하세요.';

  @override
  String get dataClearLocalSuccess => '기기 데이터를 삭제했습니다';

  @override
  String get dataClearLocalTitle => '기기 데이터 삭제';

  @override
  String get dataMoveToLocal => '클라우드 데이터를 이 기기로 이동';

  @override
  String get dataMoveToLocalConfirm => '복사와 확인 후 클라우드에서 삭제되며 이 기기, 브라우저 및 현재 브라우저 프로필에서만 볼 수 있습니다. 다른 환경에는 자동으로 나타나지 않으며 사이트 데이터를 지우면 영구적으로 사라질 수 있습니다. 계속할까요?';

  @override
  String get dataMoveToLocalFailed => '일부 데이터를 이동하지 못해 클라우드 원본을 유지했습니다.';

  @override
  String get dataMoveToLocalSuccess => '클라우드 데이터를 이 기기로 이동했습니다.';

  @override
  String get dateClear => '날짜 초기화';

  @override
  String get days => '일';

  @override
  String get delete => '삭제';

  @override
  String get deleteError => '삭제 실패';

  @override
  String get ledgerRecordDeleted => '내역을 삭제했습니다.';

  @override
  String deleteNumberedItem(int number, String name) {
    return '$number번 항목 \'$name\'을(를) 삭제할까요?';
  }

  @override
  String get deleteOk => '✅ 삭제 완료';

  @override
  String get description => '설명';

  @override
  String get discardChanges => '변경 사항 취소';

  @override
  String get dislike => '싫어함';

  @override
  String get downloaded => '✅ 다운로드가 완료되었습니다.';

  @override
  String get edit => '수정';

  @override
  String get email => '이메일';

  @override
  String get emailAlreadyInUse => '이미 사용 중인 이메일입니다.';

  @override
  String get emailNotConfirmed => '이메일이 확인되지 않았습니다';

  @override
  String get emailRateLimitExceeded => '인증 이메일 전송 요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get endDate => '종료 날짜';

  @override
  String get endsToday => '이미 시작됨, 오늘 종료';

  @override
  String get endTime => '종료 시간';

  @override
  String get englishRpgAdventureTitle => '영어 RPG 모험';

  @override
  String get enterAnswer => '답변 입력';

  @override
  String get excelColumnHeaderActivityName => '활동 이름_______________________';

  @override
  String get excelColumnHeaderAgeMax => '최대 연령';

  @override
  String get excelColumnHeaderAgeMin => '최소 연령';

  @override
  String get excelColumnHeaderDescription => '설명______';

  @override
  String get excelColumnHeaderEndDate => '종료 날짜__';

  @override
  String get excelColumnHeaderEndTime => '종료 시간';

  @override
  String get excelColumnHeaderFee => '요금';

  @override
  String get excelColumnHeaderId => '활동 id_______________________';

  @override
  String get excelColumnHeaderIsFree => '무료 ?';

  @override
  String get excelColumnHeaderIsOutdoor => '옥외 ?';

  @override
  String get excelColumnHeaderKeywords => '키워드_______________________';

  @override
  String get excelColumnHeaderMasterUrl => '활동 url_______________________';

  @override
  String get excelColumnHeaderPriceMax => '최대 가격';

  @override
  String get excelColumnHeaderPriceMin => '최소 가격';

  @override
  String get excelColumnHeaderSponsor => '관련 기관';

  @override
  String get excelColumnHeaderStartDate => '시작 날짜__';

  @override
  String get excelColumnHeaderStartTime => '시작 시간';

  @override
  String get externalLinkOpenFailed => '링크를 열 수 없습니다. 잠시 후 다시 시도해 주세요';

  @override
  String get fee => '요금';

  @override
  String get free => '무료';

  @override
  String get go => '이동';

  @override
  String get calendarChooseMonth => '연도와 월 선택';

  @override
  String get calendarPreviousYear => '이전 연도';

  @override
  String get calendarNextYear => '다음 연도';

  @override
  String get calendarBrowsingMonth => '보고 있는 달';

  @override
  String get calendarThisMonth => '이번 달';

  @override
  String get calendarBackToThisMonth => '이번 달로 돌아가기';

  @override
  String get hint => '힌트';

  @override
  String get indoor => '실내';

  @override
  String get invalidEmail => '이메일 형식이 올바르지 않습니다';

  @override
  String get isFree => '무료 ?';

  @override
  String get isOutdoor => '옥외 ?';

  @override
  String get keywords => '키워드';

  @override
  String get like => '좋다';

  @override
  String get loading => '로드 중…';

  @override
  String get loadingSections => '섹션 로드 중…';

  @override
  String get manualEntry => '직접 추가';

  @override
  String get masterUrl => '링크';

  @override
  String get eventPlaceLink => '장소와 링크';

  @override
  String get eventPlaceLinkAdd => '장소 또는 링크 추가';

  @override
  String get eventPlaceLinkSet => '링크 입력됨';

  @override
  String get eventPlaceLinkClearAddress => '주소 지우기';

  @override
  String get eventPlaceLinkClearLink => '링크 지우기';

  @override
  String get eventPlaceLinkUnrecognized => '링크 형식을 인식할 수 없습니다. 입력한 내용은 유지됩니다.';

  @override
  String get month => '월';

  @override
  String get moreActions => '더보기';

  @override
  String get networkError => '연결할 수 없습니다. 네트워크를 확인한 후 다시 시도해 주세요.';

  @override
  String get verifyingAccount => '계정을 확인하는 중…';

  @override
  String get adminPricingDeleteCheckFailed => '이 요금제를 삭제할 수 있는지 확인하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get accountVerificationFailed => '현재 계정을 확인할 수 없습니다. 다시 시도해 주세요.';

  @override
  String get subscriptionLoadFailed => '요금제 정보를 불러오지 못했습니다. 다시 시도해 주세요.';

  @override
  String get next => '다음';

  @override
  String nextFreeHour(String startTime, String endTime) {
    return '오늘 $startTime~$endTime 일정 없음';
  }

  @override
  String get nextMonth => '다음 달';

  @override
  String get noData => '데이터가 없습니다';

  @override
  String get noEmailError => '이메일을 입력해 주세요';

  @override
  String get noInfoAvailable => '이용 가능한 정보가 없습니다.';

  @override
  String get noPipes => '파이프가 없습니다';

  @override
  String get notFilled => '아직 입력하지 않음';

  @override
  String get notSupportUpload => '⚠️ 업로드를 지원하지 않음';

  @override
  String ongoingUntil(String date) {
    return '$date까지 진행 중';
  }

  @override
  String get openChatGPT => 'ChatGPT 열기';

  @override
  String get outdoor => '옥외';

  @override
  String get parsing => '분석하다';

  @override
  String get pay => '지불하다';

  @override
  String get postText => '전문을 게시하세요';

  @override
  String get previous => '이전';

  @override
  String get previousMonth => '이전 달';

  @override
  String priceEarningsRatio(String value) {
    return 'PER: $value';
  }

  @override
  String get priceMax => '최대 가격';

  @override
  String get priceMin => '최소 가격';

  @override
  String get publishedContentDeleteAdminOnly => '공개된 정보는 관리자만 삭제할 수 있습니다. 수정 후 저장하면 검토 대기 상태로 돌아갑니다.';

  @override
  String get previouslyPublishedContentDeleteAdminOnly => '이 정보는 이전에 공개되었으므로 관리자만 삭제할 수 있습니다. 계속 수정한 뒤 재검토를 요청할 수 있습니다.';

  @override
  String get submissionPermissionDenied => '현재 이 계정에는 게시물 쓰기 권한이 없습니다. 관리자에게 게시 권한 업데이트를 요청해 주세요.';

  @override
  String get publishedSubmission => '공개됨';

  @override
  String get publishedSubmissionTooltip => '이 정보는 공개되어 모든 사용자가 볼 수 있습니다.';

  @override
  String get registrationSuccessful => '가입이 완료되었습니다.';

  @override
  String relativeStrengthIndex(String value) {
    return 'RSI: $value';
  }

  @override
  String get repeatOptions => '반복 횟수';

  @override
  String get repeatOptionsEvery => '매';

  @override
  String get repeatOptionsEveryDay => '매일';

  @override
  String get repeatOptionsEveryMonth => '매월';

  @override
  String get repeatOptionsEveryTwoMonths => '2개월마다';

  @override
  String get repeatOptionsEveryTwoWeeks => '2주마다';

  @override
  String get repeatOptionsEveryWeek => '매주';

  @override
  String get repeatOptionsEveryYear => '매년';

  @override
  String get repeatOptionsOnce => '한 번';

  @override
  String get calendarRepeatSettings => '일정 반복';

  @override
  String get calendarRepeatNone => '반복 안 함';

  @override
  String get replacePhoto => '변경';

  @override
  String get requiredField => '필수 입력 항목입니다';

  @override
  String get restart => '다시 시작';

  @override
  String get replayGameLevel => '이 레벨 다시 하기';

  @override
  String get retry => '다시 시도';

  @override
  String get review => '검토';

  @override
  String get save => '저장';

  @override
  String get scrambledWords => '재배열할 단어';

  @override
  String get scrollThisArea => '이 영역에서 위아래로 스크롤';

  @override
  String get search => '검색';

  @override
  String get searchKeywords => '키워드 검색(쉼표로 구분됨)';

  @override
  String get recommendationEasySearchHint => '이름 또는 키워드 검색';

  @override
  String get recommendationAnyDate => '날짜 전체';

  @override
  String get recommendationClearDiscovery => '모두 지우기';

  @override
  String get recommendationSearchAndFilters => '검색 및 필터';

  @override
  String get recommendationViewResults => '결과 보기';

  @override
  String get recommendationCollapseFilters => '필터 접기';

  @override
  String get adjustSearchFilters => '필터 조정';

  @override
  String activeSearchFilterCount(int count) {
    return '적용된 필터 $count개';
  }

  @override
  String get recommendationMoreFilters => '필터 더 보기';

  @override
  String get recommendationCitySearch => '도시 또는 지역 검색';

  @override
  String get applyEventCities => '적용: 모든 도시';

  @override
  String applySelectedEventCities(int count) {
    return '도시 $count개 적용';
  }

  @override
  String get eventCitiesSelectionHint => '도시를 여러 개 선택할 수 있습니다. 적용을 누르면 목록이 갱신됩니다.';

  @override
  String get recommendationNoMatchingCities => '불러온 도시 중 일치하는 항목이 없습니다.';

  @override
  String get recommendationUnmarkedFilterHint => '요금, 장소 유형 또는 연령이 표시되지 않은 항목도 보여요. 방문 전에 원본 사이트에서 확인하세요.';

  @override
  String get recommendationChooseAge => '추천 연령';

  @override
  String get recommendationAnyAge => '연령 전체';

  @override
  String recommendationAgeRange(int min, int max) {
    return '$min~$max세';
  }

  @override
  String get recommendationAgeUnmarked => '연령 정보 없음';

  @override
  String get recommendationPriceUnmarked => '요금 정보 없음';

  @override
  String get recommendationVenueUnmarked => '실내·실외 정보 없음';

  @override
  String get recommendationLoadedNoMatches => '현재 불러온 추천 항목에 일치하는 결과가 없어요. 더 불러오거나 필터를 변경해 보세요.';

  @override
  String get recommendationCustomDates => '날짜 선택';

  @override
  String get secondaryCategoryLabel => '하위 분류';

  @override
  String get setAlarm => '알람 설정';

  @override
  String get setAlarmCompleted => '✅ 알람이 설정되었습니다';

  @override
  String get speak => '음성 입력';

  @override
  String get speakingText => '음성 재생';

  @override
  String get pressToPlayAudio => '누르면 음성이 재생됩니다';

  @override
  String get gameInstructions => '게임 설명';

  @override
  String get gameInstructionsGeneral => '화면 안내에 따라 문제를 완료하세요. 스피커로 음성을 재생할 수 있습니다. 마이크를 눌러 말하기를 시작하고 다시 눌러 완료하세요. 이동 가능한 블록은 목표 위치로 드래그한 뒤 답변 후 확인 또는 제출하세요.';

  @override
  String get gameInstructionsGrammar => '올바른 문법을 골라 문장을 완성하세요.';

  @override
  String get gameInstructionsSentence => '단어를 올바른 순서로 배열하세요.';

  @override
  String get gameInstructionsSpeaking => '화면에 표시된 문구를 말해 보세요.';

  @override
  String get gameInstructionsTranslation => '문제에 맞는 번역을 고르세요.';

  @override
  String get gameInstructionsSocial => '상황에 가장 알맞은 응답을 고르세요.';

  @override
  String get gameInstructionsWordSearch => '정답 글자를 순서대로 찾으세요.';

  @override
  String get gameInstructionsPuzzleMap => '조각을 맞춰 지도를 완성하세요.';

  @override
  String get gameInstructionsMonomino => '화살표로 캐릭터를 목표 지점까지 안내하세요.';

  @override
  String get gameInstructionsPolyomino => '블록을 이어 길을 완성하세요.';

  @override
  String get gameInstructionsScratch => '장애물을 피해 보물에 도착하세요.';

  @override
  String get gameInstructionsScratchMaze => '미로를 지나 보물에 도착하세요.';

  @override
  String get gameInstructionsMarioTranslation => '번역을 완성하는 단어를 모으세요.';

  @override
  String get gameHelpGoal => '레벨 목표';

  @override
  String get gameHelpControls => '조작 방법';

  @override
  String get gameHelpTips => '도움말';

  @override
  String get gameHelpChoose => '정답 선택';

  @override
  String get gameHelpArrange => '단어 타일을 끌어 순서 바꾸기';

  @override
  String get gameHelpLetters => '글자를 순서대로 누르기';

  @override
  String get gameHelpDifficulty => '난이도 선택';

  @override
  String get gameHelpDrag => '조각을 제자리로 끌기';

  @override
  String get gameHelpRotate => '블록을 눌러 회전';

  @override
  String get gameHelpBlocks => '명령 블록 연결';

  @override
  String get gameHelpRead => '스피커 또는 읽을 수 있는 텍스트를 누르세요.';

  @override
  String get gameHelpReadOnDevice => '읽기 버튼으로 이 기기에서 재생할 수 있습니다.';

  @override
  String get gameHelpNoDeviceVoice => '이 기기에는 적합한 음성이 없습니다. 온라인 읽기로 바뀌지 않습니다.';

  @override
  String get gameHelpResetBoard => '다시 플레이 버튼으로 보드를 초기화할 수 있습니다.';

  @override
  String get gameHelpRerunBlocks => '시험 실행을 다시 누르면 명령을 처음부터 실행합니다.';

  @override
  String get gameHelpMazeStep => '방향 블록 하나는 한 칸 이동합니다. 더 멀리 가려면 블록을 연결하거나 반복 블록을 쓰세요.';

  @override
  String get gameHelpReplayAfterRound => '결과 화면에서 같은 레벨을 다시 플레이할 수 있습니다.';

  @override
  String get checkOption => '체크';

  @override
  String get startSpeaking => '눌러서 말하기 시작';

  @override
  String get finishSpeaking => '눌러서 완료';

  @override
  String get answerBeforeCheck => '답변 후 확인';

  @override
  String get selectAnswer => '답 선택';

  @override
  String get dragItem => '드래그';

  @override
  String get submitAnswer => '제출';

  @override
  String get difficulty => '난이도';

  @override
  String get moveLeft => '왼쪽으로 이동';

  @override
  String get moveRight => '오른쪽으로 이동';

  @override
  String get jump => '점프';

  @override
  String get shoot => '발사';

  @override
  String get speakingTitle => '말하기';

  @override
  String get speakUp => '말해 주세요';

  @override
  String get sponsor => '관련 기관';

  @override
  String get startDate => '시작 날짜';

  @override
  String startsInDays(int count) {
    return '$count일 후 시작';
  }

  @override
  String get startsToday => '오늘 시작';

  @override
  String get startsTomorrow => '내일 시작';

  @override
  String get startTime => '시작 시간';

  @override
  String get statusNotStarted => '시작 전';

  @override
  String get subUrl => '링크';

  @override
  String get switchToList => '목록으로 전환';

  @override
  String get toBeDetermined => '미정';

  @override
  String get today => '오늘';

  @override
  String get todayLifeOverview => '오늘의 생활 요약';

  @override
  String get toggleView => '보기 전환';

  @override
  String get tooManyRequests => '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get totalAmount => '총 금액';

  @override
  String get twoOptionsRequired => '답안 선택지를 두 개 이상 입력하세요';

  @override
  String get unableToLoadDocument => '이 문서를 불러올 수 없습니다.';

  @override
  String get unknownError => '알 수 없는 오류입니다';

  @override
  String get unpublishedSubmission => '아직 공개되지 않음';

  @override
  String get unsavedChangesPrompt => '변경 사항이 저장되지 않았습니다. 취소하시겠습니까?';

  @override
  String get eventDraftLeaveTitle => '저장하지 않은 변경 사항';

  @override
  String get eventDraftLeaveHint => '이번 초안만 버립니다. 원래 기록은 바뀌지 않습니다.';

  @override
  String get eventDraftKeepEditing => '계속 편집';

  @override
  String get eventDraftDiscard => '변경 사항 버리기';

  @override
  String get uploadExcel => 'Csv 업로드';

  @override
  String get uploadFailed => '❌ 업로드 실패';

  @override
  String get uploadInProgress => '❌ 이전 파일 업로드가 아직 진행 중입니다.';

  @override
  String get uploadSuccess => '✅ 업로드 성공';

  @override
  String get url => 'URL';

  @override
  String get weekDayFri => '금';

  @override
  String get weekDayMon => '월';

  @override
  String get weekDaySat => '토';

  @override
  String get weekDaySun => '일';

  @override
  String get weekDayThu => '목';

  @override
  String get weekDayTue => '화';

  @override
  String get weekDayWed => '수';

  @override
  String get wordSearchTitle => '단어 찾기';

  @override
  String get year => '년';

  @override
  String get accountSecurity => '계정 보안';

  @override
  String get adminPasswordHelpBody => 'Life Pilot에 로그인할 수 없습니다. 비밀번호 변경을 도와주세요.\n\n처리 후 이 이메일 주소로 결과를 회신해 주세요.';

  @override
  String adminPasswordHelpEmailUnavailable(String email) {
    return '이메일 앱을 열 수 없습니다. $email로 이메일을 보내 주세요.';
  }

  @override
  String get adminPasswordHelpOpened => '이메일 앱을 열었습니다. 내용을 확인한 후 보내 주세요.';

  @override
  String get adminPasswordHelpSubject => 'Life Pilot 비밀번호 변경 요청';

  @override
  String get adminPasswordResetDescription => '요청한 사용자의 계정 이메일을 입력해 임시 비밀번호를 만드세요. 사용자에게 회신하고 로그인 후 즉시 변경하도록 안내하세요.';

  @override
  String get adminPasswordResetFailed => '임시 비밀번호를 만들 수 없습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get adminPasswordResetSend => '임시 비밀번호 만들기';

  @override
  String get adminPasswordResetTitle => '사용자 비밀번호 재설정 지원';

  @override
  String get adminPasswordResetUserEmail => '사용자 이메일';

  @override
  String get adminPasswordResetUserNotFound => '이 이메일의 사용자를 찾을 수 없습니다.';

  @override
  String get adminAccountCreateAccountType => '계정 유형';

  @override
  String get adminAccountCreateAction => '승인 후 계정 만들기';

  @override
  String get adminAccountCreateAlreadyExists => '이 이메일로 만든 계정이 이미 있습니다. 비밀번호 재설정을 이용하세요.';

  @override
  String get adminAccountCreateFailed => '계정을 만들 수 없습니다. 잠시 후 다시 시도하세요.';

  @override
  String adminAccountCreateSuccessful(String email) {
    return '$email 계정을 만들었습니다. 임시 비밀번호를 사용자에게 안전하게 전달하세요.';
  }

  @override
  String get personalAccountTitle => '일반 사용자 계정';

  @override
  String get registrationAdminApprovalTitle => '계정 생성 신청';

  @override
  String get registrationAdminApprovalDescription => '가입 시 비밀번호를 입력할 필요가 없습니다. 이메일 주소를 입력하고 신청을 제출하세요. 승인 후 계정이 생성되면 관리자가 임시 비밀번호를 회신합니다.';

  @override
  String get registrationAdminApprovalAction => '관리자에게 이메일';

  @override
  String get registrationAdminApprovalSubject => 'Life Pilot 계정 생성 신청';

  @override
  String registrationAdminApprovalBody(String accountType) {
    return '계정 유형: $accountType\n\n현재 개인정보 처리방침과 이용약관을 읽고 동의했습니다. 신청을 검토하여 계정을 생성하고 이 이메일로 결과를 회신해 주세요.';
  }

  @override
  String get registrationAdminApprovalOpened => '이메일 초안을 열었습니다. 확인 후 직접 보내세요. 계정은 아직 생성되지 않았으며 관리자 승인이 필요합니다.';

  @override
  String get adminTemporaryPasswordCopied => '임시 비밀번호를 복사했습니다.';

  @override
  String get adminTemporaryPasswordCopy => '임시 비밀번호 복사';

  @override
  String adminTemporaryPasswordCreated(String email) {
    return '$email의 임시 비밀번호를 만들었습니다.';
  }

  @override
  String get adminTemporaryPasswordInstruction => '복사하여 사용자에게 회신하고, 로그인 후 즉시 \'계정 보안\'에서 변경하도록 안내하세요.';

  @override
  String get adminTemporaryPasswordLabel => '임시 비밀번호';

  @override
  String get changePassword => '비밀번호 변경';

  @override
  String get changePasswordFailed => '현재 비밀번호를 확인한 후 다시 시도해 주세요.';

  @override
  String get changePasswordSuccessful => '비밀번호가 변경되었습니다.';

  @override
  String get confirmPassword => '비밀번호 확인';

  @override
  String get currentPassword => '현재 비밀번호';

  @override
  String get currentPasswordIncorrect => '현재 비밀번호가 올바르지 않습니다.';

  @override
  String get hidePassword => '비밀번호 숨기기';

  @override
  String get login => '  로그인  ';

  @override
  String get loginAnonymously => '게스트 로그인';

  @override
  String get loginError => '로그인 실패, 다시 시도해 주세요.';

  @override
  String get loginRelated => 'loginRelated';

  @override
  String get logout => '로그아웃';

  @override
  String get logoutConfirmation => '현재 계정에서 로그아웃하시겠습니까?';

  @override
  String get logoutError => '로그아웃 실패, 다시 시도해 주세요.';

  @override
  String get moduleAuthorization => '기능 권한';

  @override
  String get moduleAuthorizationDescription => '일반 사용자에게 추가로 허용할 기능을 설정합니다. 홈과 기능 메뉴에 함께 적용됩니다.';

  @override
  String get moduleAuthorizationLoadFailed => '기능 권한을 불러올 수 없습니다. 계정을 확인하고 다시 시도하세요.';

  @override
  String get moduleAuthorizationNoAccess => '허용된 추가 기능이 없습니다.';

  @override
  String get moduleAuthorizationNotDeployed => '기능 권한이 아직 배포되지 않았습니다. 먼저 Supabase에서 권한 SQL을 실행하세요.';

  @override
  String get moduleAuthorizationSaved => '기능 권한이 업데이트되었습니다.';

  @override
  String get moduleAuthorizationSaveFailed => '기능 권한이 올바르게 업데이트되지 않았습니다. 다시 검색한 후 재시도하세요.';

  @override
  String get moduleAuthorizationSearchFirst => '먼저 사용자 이메일을 입력하고 검색하세요.';

  @override
  String get moduleAuthorizationUserNotFound => '해당 이메일의 사용자를 찾을 수 없습니다.';

  @override
  String get newPassword => '새 비밀번호';

  @override
  String get noPasswordError => '비밀번호를 입력해 주세요';

  @override
  String get noRecoverySession => '시스템이 유효한 [확인 자격 증명] 을 찾을 수 없거나, 해당 자격 증명이 만료되었습니다.';

  @override
  String get password => '비밀번호';

  @override
  String get passwordDoesNotMeetPolicy => '새 비밀번호가 보안 요구사항을 충족하지 않습니다. 영문자, 숫자 또는 기호를 추가한 후 다시 시도해 주세요.';

  @override
  String get passwordHelpDescription => '비밀번호를 잊은 경우 관리자에게 이메일을 보내세요. 처리 후 관리자가 회신합니다.';

  @override
  String get passwordHelpTitle => '관리자 지원';

  @override
  String get passwordMismatch => '비밀번호가 일치하지 않습니다.';

  @override
  String get passwordMustBeDifferent => '새 비밀번호는 현재 비밀번호와 달라야 합니다.';

  @override
  String get passwordReauthenticationRequired => '보안을 위해 먼저 이메일 인증으로 비밀번호를 재설정해 주세요.';

  @override
  String get passwordRecoveryChoiceDescription => '인증 이메일로 직접 재설정하거나 관리자에게 이메일로 도움을 요청하세요.';

  @override
  String get passwordRecoveryChoiceTitle => '재설정 방법 선택';

  @override
  String get passwordUpdateSuccessful => '비밀번호가 변경되었습니다. 새 비밀번호로 로그인해 주세요.';

  @override
  String get register => '  회원가입  ';

  @override
  String get registerError => '회원가입 실패, 다시 시도해 주세요.';

  @override
  String get registrationVerificationRequired => '가입이 완료되었습니다. 이메일 인증 후 로그인해 주세요.';

  @override
  String get resetByEmailVerification => '인증 이메일로 재설정';

  @override
  String get resetByEmailVerificationDescription => '새 비밀번호를 설정할 수 있는 안전한 링크를 이메일로 보내드립니다.';

  @override
  String get resetPassword => '비밀번호 재설정';

  @override
  String resetPasswordCooldown(int seconds) {
    return '$seconds초 후 재전송 가능';
  }

  @override
  String get resetPasswordEmail => '비밀번호 재설정 메일이 전송되었습니다. 메일함을 확인해 주세요.';

  @override
  String get resetPasswordEmailNotFound => '등록되지 않은 이메일입니다';

  @override
  String get resetPasswordError => '비밀번호 재설정에 실패했습니다. 다시 시도해 주세요.';

  @override
  String get showPassword => '비밀번호 표시';

  @override
  String get updatePassword => '비밀번호 변경';

  @override
  String get weakPassword => '비밀번호는 8자 이상이어야 합니다.';

  @override
  String get wrongUserPassword => '이메일 또는 비밀번호가 잘못되었습니다';

  @override
  String get dashboardLoadFailed => '정보를 불러오지 못했습니다. 잠시 후 다시 시도해 주세요';

  @override
  String get dashboardUpdatingCard => '업데이트 중…';

  @override
  String get dashboardShowingPrevious => '업데이트에 실패해 이전 데이터를 표시합니다.';

  @override
  String get dashboardSettingSaveFailed => '설정을 저장하지 못했습니다. 잠시 후 다시 시도해 주세요';

  @override
  String get dashboardAccountInUse => '사용 중';

  @override
  String get dashboardAccountClearSelection => '기본 계정 선택 해제';

  @override
  String get dashboardAccountClearHint => '홈의 선택만 해제됩니다. 계정이나 기록은 삭제되지 않습니다.';

  @override
  String get dashboardAccountOneEntry => '이 기록에만 사용';

  @override
  String get home => '홈';

  @override
  String get homeInsightDiscover => '오늘 일정이 없습니다. 관심 있는 이벤트나 장소부터 찾아보세요.';

  @override
  String get homeInsightReadyForReview => '오늘 일정이 추억, 수입·지출, 포인트와 연결되어 한 번에 정리할 수 있습니다.';

  @override
  String homeInsightResolveConflicts(int count) {
    return '오늘과 내일 일정 $count개의 시간이 겹칩니다. 먼저 일정을 조정해 보세요.';
  }

  @override
  String homeInsightReviewOverdue(int count) {
    return '오늘 종료된 일정 $count개가 아직 확인되지 않았습니다. 중요한 일을 확인해 주세요.';
  }

  @override
  String get homeJourneyReviewHint => '일정을 완료할 때 아래 항목도 함께 기록할 수 있습니다.';

  @override
  String get language => '언어';

  @override
  String get languageChinese => '중국어';

  @override
  String get languageEnglish => '영어';

  @override
  String get languageJapanese => '일본어';

  @override
  String get languageKorean => '한국어';

  @override
  String get pageRelated => 'pageRelated';

  @override
  String get pageSelectorTooltip => '기능 메뉴';

  @override
  String get settings => '설정';

  @override
  String get userMenuButton => '사용자 메뉴';

  @override
  String get accountDeletionCloudOnly => '계정 삭제 요청은 클라우드 모드에서만 사용할 수 있습니다. 먼저 저장 위치를 클라우드로 변경하세요.';

  @override
  String get adminPricingAccountingQuota => '회계 내역';

  @override
  String get adminPricingAnswerDays => '답변 기록 일수';

  @override
  String get adminPricingCalendarQuota => '일정 수';

  @override
  String get adminPricingCreate => '버전 생성';

  @override
  String get adminPricingCreated => '새 요금 버전이 생성되었습니다. 기존 혜택은 유지됩니다';

  @override
  String adminPricingCreateFailed(String error) {
    return '요금 버전을 저장할 수 없습니다: $error';
  }

  @override
  String adminPricingDeleteConfirmation(String name) {
    return '$name을(를) 삭제하시겠습니까? 어떤 구독이나 권한에서도 사용하지 않는 경우에만 삭제할 수 있습니다.';
  }

  @override
  String get adminPricingDeleted => '요금 버전이 삭제되었습니다.';

  @override
  String get adminPricingDeleteInUse => '사용된 버전은 수정하거나 삭제할 수 없습니다. 새 버전을 만드세요.';

  @override
  String get adminPricingPriceRule => '무료 요금은 0이며, 유료 요금은 0보다 커야 합니다.';

  @override
  String get adminPricingDeleteTitle => '요금 버전 삭제';

  @override
  String get adminPricingEffectiveDate => '적용일';

  @override
  String get adminPricingGameQuota => '사용자 문제';

  @override
  String get adminPricingImageQuota => '이미지 용량 (MB)';

  @override
  String get adminPricingLocalZeroUnlimited => '기기 핵심 기록과 문제 수의 0은 무제한입니다. 클라우드 게시물 한도는 별도로 설정합니다.';

  @override
  String get adminPricingMemoryQuota => '추억';

  @override
  String get adminPricingPointQuota => '포인트 내역';

  @override
  String get adminPricingQuarterlyPrice => '분기 요금 (TWD)';

  @override
  String get adminPricingRequired => '버전 이름과 모든 숫자를 입력하세요';

  @override
  String get adminPricingShareQuota => '일정 공유 인원';

  @override
  String get adminPricingSubtitle => '이후 결제와 추가 구매에만 적용';

  @override
  String get adminPricingTitle => '사용자 요금 버전 생성';

  @override
  String get adminPricingUpdate => '버전 업데이트';

  @override
  String get adminPricingUpdated => '사용자 요금 버전이 업데이트되었습니다. 기존 구독 혜택은 유지됩니다';

  @override
  String get adminPricingVersionHint => '예: 2026-Q4';

  @override
  String get adminPricingVersionName => '버전 이름';

  @override
  String get adminSubscriptionAddQuota => '현재 혜택을 유지하고 한도 추가';

  @override
  String get adminSubscriptionAddQuotaHint => '새 한도를 만료되지 않은 한도에 더합니다';

  @override
  String get adminSubscriptionCloud => '클라우드';

  @override
  String get adminSubscriptionDeleteAll => '모든 구독 및 한도 설정 삭제';

  @override
  String adminSubscriptionDeleteConfirmation(String email) {
    return '$email의 구독 및 한도 설정을 삭제할까요? 사용자 데이터는 삭제되지 않습니다.';
  }

  @override
  String get adminSubscriptionDeleted => '구독 및 한도 설정을 삭제했습니다.';

  @override
  String adminSubscriptionDeleteEntitlementConfirmation(String version) {
    return '$version 한도 한 건만 삭제할까요? 다른 한도와 사용자 데이터는 유지됩니다.';
  }

  @override
  String get adminSubscriptionDeleteTitle => '구독 설정 삭제';

  @override
  String get adminSubscriptionEmail => '사용자 이메일';

  @override
  String get adminSubscriptionEmailOrAllHint => '이메일을 입력해 개별 조회하거나 비운 채 검색해 전체를 표시하세요.';

  @override
  String get adminSubscriptionAllUsers => '모든 사용자의 구독 및 합산 한도';

  @override
  String adminSubscriptionActiveCount(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '유효 한도 $countString건';
  }

  @override
  String get adminSubscriptionEntitlementDeleted => '이 한도를 삭제했습니다. 다른 한도는 유지됩니다.';

  @override
  String get adminSubscriptionEntitlements => '생성된 한도';

  @override
  String get adminSubscriptionExpiry => '혜택 만료일';

  @override
  String get adminSubscriptionExpiryMustBeFuture => '만료일은 현재보다 이후여야 합니다. 같은 날 만료하려면 내일 이후를 선택하세요.';

  @override
  String get adminSubscriptionSimilarQuotaTitle => '유효한 한도가 있습니다';

  @override
  String get adminSubscriptionSimilarQuotaMessage => '이 사용자에게 유효한 한도가 있습니다. 그래도 하나 더 추가할까요?';

  @override
  String get adminSubscriptionAddQuotaConfirm => '그래도 추가';

  @override
  String get adminSubscriptionExtend => '연장';

  @override
  String get adminSubscriptionExtend90Days => '90일 연장';

  @override
  String get adminSubscriptionExtended => '구독 기간이 90일 연장되었습니다.';

  @override
  String adminSubscriptionExtendedDays(int days) {
    return '구독 기간이 $days일 연장되었습니다.';
  }

  @override
  String get adminSubscriptionExtensionDays => '연장 일수';

  @override
  String get adminSubscriptionFree => '무료';

  @override
  String get adminSubscriptionInactiveWarning => '3개월간 변경이 없으면 계정과 클라우드 데이터가 삭제됩니다.';

  @override
  String get adminSubscriptionInvalidExtensionDays => '1~3650일 사이의 숫자를 입력하세요.';

  @override
  String get adminSubscriptionLoadedForEditing => '현재 구독을 불러왔습니다. 수정 후 저장할 수 있습니다.';

  @override
  String get adminSubscriptionLocal => '기기 무제한';

  @override
  String get adminSubscriptionLookupRequired => '먼저 데이터를 조회해 주세요.';

  @override
  String get adminSubscriptionMultiplier => '한도 배수';

  @override
  String get adminSubscriptionNoExpiry => '무료 요금제는 만료일이 없습니다';

  @override
  String get adminSubscriptionNoPricing => '먼저 요금 버전을 생성하세요';

  @override
  String get adminSubscriptionNote => '추가 설명';

  @override
  String get adminSubscriptionNotFound => '구독 정보가 없습니다';

  @override
  String get adminSubscriptionNotFoundCreate => '이 사용자의 새 구독을 만들 수 있습니다.';

  @override
  String get adminSubscriptionPaid => '유료';

  @override
  String get adminSubscriptionPlan => '요금제';

  @override
  String get adminSubscriptionPricingVersion => '요금 버전';

  @override
  String get adminSubscriptionSave => '구독 저장';

  @override
  String get adminSubscriptionSaved => '구독 설정을 저장했습니다';

  @override
  String adminSubscriptionSaveFailed(String error) {
    return '저장 실패: $error';
  }

  @override
  String get adminSubscriptionStoragePlan => '저장 요금제';

  @override
  String get adminSubscriptionSubtitle => '구매 당시 요금과 한도 적용';

  @override
  String adminSubscriptionTimes(int count) {
    return '$count배';
  }

  @override
  String get adminSubscriptionTitle => '구독 관리';

  @override
  String get adminSubscriptionUserNotFound => '사용자 계정을 찾을 수 없습니다';

  @override
  String get adminVendorPricingCreated => '주최자 요금 버전을 생성했습니다.';

  @override
  String get adminVendorPricingSubtitle => '향후 구매는 최신 효력 버전을 사용하며 기존 권한은 구매 시점의 내용을 유지합니다.';

  @override
  String get adminVendorPricingTitle => '업체 요금 버전 생성';

  @override
  String get adminVendorPricingUpdated => '주최자 요금 버전을 업데이트했습니다.';

  @override
  String get adminVendorSubscriptionSaved => '주최자 구독을 저장했습니다.';

  @override
  String get adminVendorSubscriptionSubtitle => '요금 버전, 한도 배수 및 만료일을 지정합니다.';

  @override
  String get adminVendorSubscriptionTitle => '주최자 구독 관리';

  @override
  String get calendarInvitationQuotaExceeded => '캘린더 공유 한도에 도달했습니다. 기존 공유를 삭제하거나 요금제를 변경하세요.';

  @override
  String get dataCleanupCloudExplanation => '클라우드 초과 현황을 확인한 뒤 초과분만 또는 전체 데이터를 삭제할 수 있습니다.';

  @override
  String get dataStorageCloud => '클라우드';

  @override
  String get dataStorageCloudWarning => '클라우드 데이터는 여러 기기에서 사용할 수 있으며 요금제 한도가 적용됩니다.';

  @override
  String get dataStorageLocal => '이 기기';

  @override
  String get localAccessRequired => '이 계정에는 기기 저장 권한이 아직 활성화되지 않았습니다.';

  @override
  String get calendarHolidaysUnavailable => '일부 공휴일 정보를 확인할 수 없습니다.';

  @override
  String get calendarLoadingEvents => '이번 달 일정을 불러오는 중…';

  @override
  String calendarDayReading(String date) {
    return '$date 일정을 불러오는 중…';
  }

  @override
  String calendarDayReadFailed(String date) {
    return '$date 일정을 불러오지 못했어요.';
  }

  @override
  String get calendarRefreshingEvents => '이번 달 일정을 새로고침하는 중…';

  @override
  String get calendarShowingPreviousEvents => '새로고침에 실패하여 마지막으로 불러온 일정을 표시합니다.';

  @override
  String get dataStorageLocalWarning => '로컬 데이터는 이 기기, 브라우저 및 현재 브라우저 프로필에서만 볼 수 있습니다. 다른 기기, 브라우저 또는 프로필에는 자동으로 나타나지 않습니다. 앱을 삭제하거나 사이트 또는 브라우저 데이터를 지우면 영구적으로 사라질 수 있습니다. 요금제 한도 내에서는 클라우드로 다시 이동할 수 있습니다.';

  @override
  String get storageSettingsCurrentLocation => '현재 저장 위치';

  @override
  String get storageSettingsTransfer => '데이터 이동';

  @override
  String get storageSettingsReconnectToTransfer => '데이터를 이동하려면 온라인 상태에서 다시 로그인하세요.';

  @override
  String get storageSettingsTransferDescription => '데이터를 이동하면 저장 위치가 변경됩니다. 실행 전에 확인을 요청합니다.';

  @override
  String get storageSettingsExportDescription => '원본을 이동하거나 삭제하지 않고 사본을 내보냅니다.';

  @override
  String get storageExportScope => '내보내기 범위';

  @override
  String get dataExportCalendar => '캘린더';

  @override
  String get dataExportAccounting => '가계부 계정과 내역';

  @override
  String get dataExportPoints => '포인트 계정과 내역';

  @override
  String get storageExportEmpty => '이 범위에 내보낼 데이터가 없습니다.';

  @override
  String get storageExportWorking => '내보내는 중…';

  @override
  String get storageSettingsDeviceExportOnly => '이 화면에서는 이 기기에 저장된 데이터만 내보낼 수 있습니다.';

  @override
  String get storageSettingsCleanupDescription => '정리하면 데이터가 삭제됩니다. 확정하기 전에 대상 범위를 확인하세요.';

  @override
  String get dataStorageTitle => '저장 위치';

  @override
  String dataUploadQuotaExceeded(String resource, int used, int incoming, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat incomingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String incomingString = incomingNumberFormat.format(incoming);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return '업로드 취소: $resource은(는) 현재 클라우드에서 $usedString개를 사용 중이며, 이번 $incomingString개를 추가하면 요금제 한도 $quotaString개를 초과합니다.';
  }

  @override
  String get dataUploadToCloud => '로컬 데이터를 클라우드에 업로드(관리자)';

  @override
  String get dataUploadToCloudAction => '로컬 데이터를 클라우드로 이동';

  @override
  String get dataUploadToCloudConfirm => '클라우드 데이터와 충돌하지 않는 항목만 업로드합니다. 실패한 항목은 이 기기에 남습니다. 계속할까요?';

  @override
  String get dataUploadToCloudFailed => '일부 로컬 데이터를 업로드하지 못해 이 기기에 유지했습니다.';

  @override
  String get dataUploadToCloudSuccess => '로컬 데이터를 클라우드에 업로드했습니다.';

  @override
  String get quotaFreePeriodActive => '현재 적용 중';

  @override
  String get quotaFreePeriodAutomaticHint => '설정한 시작 시각부터 종료 시각까지만 용량 제한을 중지합니다.';

  @override
  String get quotaFreePeriodClear => '설정 삭제';

  @override
  String get quotaFreePeriodClearConfirm => '용량 무제한 기간을 삭제할까요? 기존 요금제 한도가 즉시 적용됩니다.';

  @override
  String get quotaFreePeriodCleared => '용량 무제한 프로모션을 삭제했습니다.';

  @override
  String get quotaFreePeriodDescription => '이 기간에 추가한 클라우드 데이터는 요금제 한도에 포함되지 않습니다. 종료 후에는 기존 한도가 자동 적용됩니다.';

  @override
  String get quotaFreePeriodDisabled => '사용 안 함';

  @override
  String get quotaFreePeriodEdit => '기간 수정';

  @override
  String get quotaFreePeriodEmpty => '설정된 용량 무제한 기간이 없습니다.';

  @override
  String get quotaFreePeriodEnabled => '이 기간 사용';

  @override
  String get quotaFreePeriodEnd => '종료 일시';

  @override
  String get quotaFreePeriodEnded => '종료됨';

  @override
  String get quotaFreePeriodInvalidRange => '종료 일시는 시작 일시보다 늦어야 합니다.';

  @override
  String get quotaFreePeriodName => '프로모션 이름';

  @override
  String get quotaFreePeriodNew => '기간 만들기';

  @override
  String get quotaFreePeriodSaved => '용량 무제한 프로모션을 저장했습니다.';

  @override
  String get quotaFreePeriodSaveFailed => '용량 무제한 프로모션을 저장하지 못했습니다.';

  @override
  String get quotaFreePeriodScheduled => '시작 예정';

  @override
  String get quotaFreePeriodStart => '시작 일시';

  @override
  String get quotaFreePeriodTitle => '용량 무제한 프로모션';

  @override
  String get quotaFreePeriodTargetAccounts => '적용 계정';

  @override
  String get quotaFreePeriodTargetAccountsHint => '여러 이메일을 쉼표 또는 줄바꿈으로 구분해 입력하세요. 비워 두면 모든 일반 사용자에게 적용됩니다.';

  @override
  String get quotaFreePeriodAllUsers => '모든 일반 사용자에게 적용';

  @override
  String quotaFreePeriodSelectedUsers(int count) {
    return '지정한 $count개 계정에만 적용';
  }

  @override
  String get quotaFreePeriodUserBanner => '프로모션 기간에는 새 데이터를 무제한으로 추가하고 클라우드와 이 기기 사이를 자유롭게 전환할 수 있습니다. 종료 후에는 기존 요금제 한도가 다시 적용됩니다.';

  @override
  String get quotaFreePeriodUserBannerShort => '프로모션 기간에는 새 데이터를 무제한으로 추가할 수 있습니다.';

  @override
  String get quotaFreePeriodDetailsHint => '상세 보기';

  @override
  String quotaFreePeriodEndsOn(String date) {
    return '프로모션은 $date에 종료됩니다.';
  }

  @override
  String get quotaFreePeriodEndingToday => '프로모션이 오늘 종료됩니다.';

  @override
  String quotaFreePeriodEndingInDays(int days) {
    return '프로모션이 $days일 후 종료됩니다.';
  }

  @override
  String get quotaFreePeriodReminderDays => '종료 전 알림 일수(선택)';

  @override
  String get quotaFreePeriodReminderDaysHint => '비워 두면 마지막 날까지 기본 프로모션 안내만 표시합니다.';

  @override
  String get quotaFreePeriodReminderDaysInvalid => '알림 일수는 1~365로 입력하거나 비워 두세요.';

  @override
  String quotaFreePeriodReminderSummary(int days) {
    return '종료 $days일 전부터 사용자에게 알림';
  }

  @override
  String get quotaFreePeriodUnnamed => '이름 없는 프로모션';

  @override
  String get recordCategoryAllowance => '수당';

  @override
  String get subscriptionActualQuotaTitle => '현재 버전 및 실제 한도';

  @override
  String subscriptionCloudVersionName(String version) {
    return '클라우드 $version';
  }

  @override
  String get subscriptionCommonFeatures => '두 요금제 모두 제공';

  @override
  String get subscriptionCommonFeaturesDetail => '캘린더, 회계, 포인트, 추천 이벤트와 장소, 관리자 문제 은행. 기기 저장 데이터는 무제한입니다. 주식과 비즈니스 플랜은 관리자 전용입니다.';

  @override
  String get subscriptionCurrentAdmin => '현재 권한: 관리자(무제한)';

  @override
  String get subscriptionCurrentCloudPlus => '현재: 클라우드 Plus';

  @override
  String get subscriptionCurrentFree => '현재 요금제: 클라우드 무료';

  @override
  String get subscriptionCurrentLocalPlus => '현재: 로컬 Plus';

  @override
  String get subscriptionDeleteRecordHint => '삭제하면 오늘 소계와 총계도 다시 계산됩니다.';

  @override
  String subscriptionDowngradeWarning(String date) {
    return '클라우드 데이터가 무료 한도를 초과했습니다. $date까지 초과 데이터를 이동하거나 삭제하세요.';
  }

  @override
  String subscriptionExpiringSoon(int days) {
    return '구독이 $days일 이내에 만료됩니다';
  }

  @override
  String subscriptionPartialExpiringSoon(int days) {
    return '일부 구독이 $days일 이내에 만료됩니다';
  }

  @override
  String get subscriptionPartialExpiryImpact => '다른 구독은 계속 유효합니다. 만료 후 남는 누적 한도는 아래와 같습니다.';

  @override
  String get subscriptionExpiringCloudImpact => '만료 후에는 남은 유효 클라우드 한도가 적용되며, 유료 한도가 없으면 무료 한도로 전환됩니다. 초과 데이터는 유예 기간 후 정리 대상이 됩니다.';

  @override
  String get subscriptionExpiringLocalImpact => '갱신하지 않아도 적용 가능한 기기 저장 무료 요금제가 있으면 추가하거나 수정할 수 있습니다. 그렇지 않으면 기기 데이터는 조회하거나 삭제만 할 수 있습니다.';

  @override
  String get subscriptionLocalNoCalendarSharing => '캘린더 공유는 클라우드 저장 모드에서만 사용할 수 있습니다.';

  @override
  String get subscriptionQuotaScheduleTitle => '만료 후 한도 변화';

  @override
  String subscriptionQuotaAfterExpiry(String date) {
    return '$date 만료 후 사용 가능 한도';
  }

  @override
  String get subscriptionEffectiveDate => '적용일';

  @override
  String get subscriptionFreeName => '클라우드 무료';

  @override
  String get subscriptionFreePrice => 'NT\$0';

  @override
  String get subscriptionImagePlusOnly => '이미지 업로드는 Plus에서 사용할 수 있습니다.';

  @override
  String get subscriptionImageStorage => '이미지 용량';

  @override
  String get subscriptionInactiveAccountWarning => '무료 계정은 만료일이 없습니다. 3개월 동안 데이터를 추가하거나 변경하지 않으면 계정과 클라우드 데이터가 자동 삭제됩니다.';

  @override
  String get subscriptionLatestLocalVersionTitle => '다음 결제에 적용되는 로컬 Plus 버전';

  @override
  String get subscriptionLocalAnswerHistory => '이 기기의 답변 기록 수 제한 없음';

  @override
  String get subscriptionLocalPaidFeature => '구독 기간에는 이 기기의 기록과 이미지 수에 제한이 없으며 다른 기기에 자동 표시되지 않습니다';

  @override
  String get subscriptionCloudSubmissionUsage => '클라우드 제출 사용량';

  @override
  String get subscriptionLocalPaidName => '기기 Plus';

  @override
  String subscriptionLocalUsage(int used) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);

    return '이 기기: $usedString개／제한 없음';
  }

  @override
  String subscriptionLocalVersionName(String version) {
    return '기기 $version';
  }

  @override
  String subscriptionNextCloudVersionName(String version) {
    return '다음 결제: 클라우드 $version';
  }

  @override
  String get subscriptionNextCloudVersionTitle => '다음 결제에 적용되는 클라우드 버전';

  @override
  String subscriptionNextLocalVersionName(String version) {
    return '다음 결제: 기기 $version';
  }

  @override
  String get subscriptionNextVersionTitle => '다음 결제에 적용될 최신 버전';

  @override
  String subscriptionOverageItem(String resource, int used, int quota, int excess) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat excessNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String excessString = excessNumberFormat.format(excess);

    return '$resource: $usedString/$quotaString ($excessString개 초과)';
  }

  @override
  String get subscriptionPlansTitle => '요금제 및 구독';

  @override
  String get subscriptionPlusName => '클라우드 Plus';

  @override
  String get subscriptionPlusPersonalRecords => '캘린더, 회계, 포인트, 추억 클라우드 데이터 각 300개';

  @override
  String get subscriptionPlusPrice => '분기 NT\$129부터';

  @override
  String get subscriptionPricingVersion => '현재 버전';

  @override
  String get subscriptionPurchaseComingSoon => '인앱 구독 출시 예정';

  @override
  String get subscriptionPurchaseExplanation => '현재 Plus를 구매할 수 없습니다. 스토어 결제가 시작되면 이 페이지에 공식 가격, 갱신 조건, 구매, 구매 복원 및 구독 관리 기능이 표시됩니다.';

  @override
  String get subscriptionQuarterlyPayment => '분기 결제액';

  @override
  String get subscriptionQuotaMultiplier => '한도 배수';

  @override
  String get subscriptionQuotaReached => '현재 요금제의 한도에 도달했습니다. 기존 데이터를 삭제한 후 추가하거나 Plus로 업그레이드하세요.';

  @override
  String subscriptionQuotaReachedDetail(int used, int quota, int remaining) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat remainingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String remainingString = remainingNumberFormat.format(remaining);

    return '클라우드 한도에 도달했습니다. $quotaString개 중 $usedString개를 사용 중이며 $remainingString개를 더 추가할 수 있습니다. 기존 데이터를 삭제하거나 이 기기로 전환하거나 Plus로 업그레이드하세요.';
  }

  @override
  String get subscriptionRenewalRequired => '변경이 거부되었습니다. 한도를 새로고침하고 문제가 계속되면 관리자에게 문의하세요.';

  @override
  String subscriptionUsage(int used, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return '사용 $usedString／$quotaString';
  }

  @override
  String subscriptionValidUntil(String date) {
    return '유효 기간: $date';
  }

  @override
  String subscriptionVersionOffer(String version, String date, int price) {
    return '$version · $date 적용 · 분기 NT\$$price';
  }

  @override
  String get vendorContentQuotaReached => '활성 게시 한도가 찼습니다. 진행 중인 자료를 삭제하거나 주최자 요금제를 업그레이드하세요.';

  @override
  String get vendorImageQuotaReached => '주최자 이미지 한도가 찼습니다. 이미지를 삭제하거나 주최자 요금제를 업그레이드하세요.';

  @override
  String vendorPlanActivityQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '만료되지 않은 활동 게시물 최대 $countString개';
  }

  @override
  String vendorPlanAttractionQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '만료되지 않은 장소 게시물 최대 $countString개';
  }

  @override
  String vendorPlanImageQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '이미지 용량 $countString MB';
  }

  @override
  String get vendorPricingActiveOnlyNote => '한도는 아직 종료되지 않은 자료만 계산합니다. 종료된 자료는 활성 게시 한도를 사용하지 않습니다.';

  @override
  String get vendorPricingDescription => '무료로 시작하고 필요에 따라 공개 자료 수와 분석 기간을 늘릴 수 있습니다.';

  @override
  String get vendorPricingTitle => '주최자 요금제';

  @override
  String get vendorQuotaFullHint => '한도가 가득 찼습니다. 업그레이드하거나 진행 중인 게시물을 삭제하세요.';

  @override
  String get vendorQuotaNearFullHint => '한도가 거의 찼습니다. 다음 게시물 전에 요금제를 확인하세요.';

  @override
  String vendorQuotaRemaining(int count, String suffix) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '남은 한도 $countString$suffix';
  }

  @override
  String get weatherClouds => '흐림';

  @override
  String get addToSchedule => '일정에 추가';

  @override
  String get addToCalendarHint => '캘린더에 추가';

  @override
  String get addToMemoryHint => '추억에 추가';

  @override
  String get copyContent => '내용 복사';

  @override
  String get copyContentHint => '원본은 변경하지 않고 독립된 새 기록을 만듭니다.';

  @override
  String get copyToPage => '복사 위치';

  @override
  String get copyCalendarDestinationHint => '캘린더에 새 일정을 추가해요.';

  @override
  String get copyMemoryDestinationHint => '새 추억으로 저장해요.';

  @override
  String get copyRefreshPending => '화면을 새로고침하지 못했어요.';

  @override
  String get addSchedule => '일정 추가';

  @override
  String get calendarCancelAllShares => '모든 공유 중지';

  @override
  String get calendarCancelSingleShare => '이 일정 공유 중지';

  @override
  String get calendarInvitationAccept => '수락';

  @override
  String get calendarInvitationAccepted => '수락됨';

  @override
  String get calendarInvitationAccountNotFound => '계정을 찾을 수 없습니다.';

  @override
  String get calendarInvitationDecline => '거절';

  @override
  String get calendarInvitationDeclined => '거절됨';

  @override
  String get calendarInvitationDuplicate => '이 일정은 이미 이 계정과 공유되어 있습니다.';

  @override
  String get calendarInvitationEventUnavailable => '선택한 일정이 없거나 공유할 수 없습니다. 새로고침 후 다시 선택해 주세요.';

  @override
  String get calendarInvitationFailed => '캘린더 초대를 업데이트할 수 없습니다.';

  @override
  String calendarInvitationFailedWithReason(String reason) {
    return '캘린더 초대를 업데이트할 수 없습니다: $reason';
  }

  @override
  String get calendarInvitationPending => '대기 중';

  @override
  String get calendarInvitationRevoked => '공유 중지됨';

  @override
  String get calendarInvitationSelfInvite => '자신의 계정은 초대할 수 없습니다.';

  @override
  String get calendarInvitationSent => '초대를 보냈습니다.';

  @override
  String get calendarInvitationStateChanged => '초대 상태가 변경되었습니다. 새로고침 후 다시 시도해 주세요.';

  @override
  String get calendarWholeShare => '전체 캘린더 (편집 및 삭제 가능)';

  @override
  String get calendarWholeShareDescription => '초대를 수락하면 상대방이 기존 일정과 앞으로 추가할 일정을 조회, 편집, 삭제할 수 있습니다. 삭제는 원본 일정에 적용됩니다. 권한은 취소할 수 있습니다.';

  @override
  String get calendarSelectedReadOnly => '선택한 일정을 읽기 전용으로 공유합니다.';

  @override
  String get calendarInvite => '조회자 초대';

  @override
  String get calendarSendShare => '공유 보내기';

  @override
  String get calendarInviteHint => '이메일을 쉼표 또는 줄바꿈으로 구분해 입력하세요';

  @override
  String get calendarDayEmpty => '이날은 일정이 없습니다.';

  @override
  String get calendarNoShareableEvents => '공유할 수 있는 일정이 없습니다.';

  @override
  String get calendarNoSharedEvents => '현재 공유 중인 일정이 없습니다.';

  @override
  String get calendarReceivedInvitations => '받은 초대';

  @override
  String get calendarSearchEmail => '이메일';

  @override
  String get calendarSearchEvent => '일정';

  @override
  String get calendarSelectEventRequired => '공유할 일정을 하나 이상 선택하세요.';

  @override
  String get calendarSentInvitations => '보낸 초대';

  @override
  String get calendarShareAllEvents => '모든 일정 공유';

  @override
  String calendarSharedBy(String account) {
    return '$account 님이 공유';
  }

  @override
  String get calendarSharedReadOnly => '공유 캘린더 · 읽기 전용';

  @override
  String get calendarShareEvents => '공유할 일정 선택';

  @override
  String get calendarSharing => '공유 캘린더';

  @override
  String get calendarSharingUpdated => '캘린더 공유가 업데이트되었습니다.';

  @override
  String get calendarStopReceiving => '보기 중지';

  @override
  String get pagCalendar => 'pagCalendar';

  @override
  String get reminderOptions => '알림 시간';

  @override
  String get reminderOptions15MinutesBefore => '15분 전';

  @override
  String get reminderOptions30MinutesBefore => '30분 전';

  @override
  String get reminderOptionsDefaultDayBefore8am => '전날 오전 8시';

  @override
  String get reminderOptionsDefaultSameDay8am => '당일 오전 8시';

  @override
  String get reminderOptionsOneHourBefore => '1시간 전';

  @override
  String get reminderOptionsOneMonthBefore => '1개월 전';

  @override
  String get reminderOptionsOneWeekBefore => '1주 전';

  @override
  String get reminderOptionsTwoDaysBefore => '2일 전';

  @override
  String get reminderOptionsTwoWeeksBefore => '2주 전';

  @override
  String get scheduleAlreadyStarted => '일정이 이미 시작됨';

  @override
  String get scheduleAwaitingReview => '확인 대기 일정';

  @override
  String scheduleConflictBeforeSave(int count, String details) {
    return '이 시간이 완료되지 않은 일정 $count개와 겹칩니다:\n$details\n그래도 저장할까요?';
  }

  @override
  String get calendarConflictTitle => '일정 시간 겹침';

  @override
  String get calendarConflictDraft => '이번 일정';

  @override
  String get calendarConflictExisting => '기존 일정';

  @override
  String get calendarConflictOverlap => '겹치는 시간';

  @override
  String get calendarConflictBackToEdit => '편집으로 돌아가기';

  @override
  String get calendarConflictSaveAnyway => '그래도 저장';

  @override
  String get calendarConflictReadFailed => '일정이 겹치는지 확인하지 못했습니다. 저장되지 않았습니다.';

  @override
  String scheduleConflictCount(int count) {
    return '오늘과 내일 일정 시간이 $count건 겹칩니다';
  }

  @override
  String scheduleConflictToday(int count) {
    return '오늘 일정 시간 겹침 $count건';
  }

  @override
  String scheduleConflictTomorrow(int count) {
    return '내일 일정 시간 겹침 $count건';
  }

  @override
  String get scheduleDuplicateConfirmation => '이 항목은 이미 캘린더에 있습니다. 다시 추가할까요?';

  @override
  String get scheduleNeedsReview => '일정이 종료되었습니다. 완료 여부를 확인해 주세요.';

  @override
  String scheduleNeedsReviewCount(int count) {
    return '확인이 필요한 일정 $count개';
  }

  @override
  String scheduleStartsInHours(int count) {
    return '$count시간 후 시작';
  }

  @override
  String scheduleStartsInMinutes(int count) {
    return '$count분 후 시작';
  }

  @override
  String get todaySchedule => '오늘의 일정';

  @override
  String tomorrowScheduleCount(int count) {
    return '내일 일정 $count개';
  }

  @override
  String get upcomingSchedule => '향후 일정';

  @override
  String viewRemainingSchedules(int count) {
    return '나머지 일정 $count개 보기';
  }

  @override
  String get attractionAddEdit => '명소 추가/수정';

  @override
  String get completeEventMessage => '이 여정이 완료되면 오늘의 목록에서 사라집니다.';

  @override
  String get completeEventTitle => '여행 일정을 완성하세요';

  @override
  String get eventCompletionOnly => '일정만 완료';

  @override
  String get eventCompletionOptional => '추가 기록 (선택)';

  @override
  String get eventCompletionReview => '추가할 기록';

  @override
  String get eventCompletionNoAccount => '계정을 선택하지 않아도 일정을 완료할 수 있습니다.';

  @override
  String get eventCompletionEnterAmount => '0보다 큰 값을 입력하세요';

  @override
  String get eventCompletionRetryReminder => '알림 다시 시도';

  @override
  String get eventAdd => '이벤트 추가';

  @override
  String get eventAddEdit => '이벤트 추가/편집';

  @override
  String get eventAddOk => '✅ 이벤트가 추가되었습니다';

  @override
  String get eventAddSub => '하위 항목 추가';

  @override
  String get calendarSubEvents => '하위 일정';

  @override
  String get calendarAddSubEvent => '하위 일정 추가';

  @override
  String get calendarUntitledSubEvent => '제목 없는 하위 일정';

  @override
  String get calendarRemoveSubEvent => '하위 일정 제거';

  @override
  String get eventAlreadyExists => '이미 존재하는 이벤트입니다';

  @override
  String get eventCompleted => '일정을 완료했습니다';

  @override
  String get eventCompletionNotConfirmed => '일정이 완료되었는지 확인하지 못했습니다. 다시 시도하기 전에 캘린더를 확인하세요.';

  @override
  String get eventCompletionAccountsChanged => '자주 쓰는 계정이 변경되었거나 전환 중입니다. 선택된 계정을 확인한 뒤 아직 추가하지 않은 내역을 등록하세요.';

  @override
  String get eventCompletionRolledBack => '일정과 선택한 내역이 저장되지 않았습니다.';

  @override
  String eventCompletionUnconfirmed(String items) {
    return '확인하지 못한 항목: $items';
  }

  @override
  String get eventCompletionCheckBeforeAdding => '다시 입력하기 전에 해당 기록이 이미 있는지 확인하세요.';

  @override
  String get eventCompletionMemoryKept => '이미 등록된 추억이 있어 기존 내용을 변경하지 않았습니다.';

  @override
  String get eventCompletionAlreadyDone => '이미 완료된 일정입니다. 관련 기록은 추가하지 않았습니다.';

  @override
  String get eventCompletionNotFound => '일정을 찾을 수 없어 관련 기록을 추가하지 않았습니다.';

  @override
  String get calendarCompletionReminderNotUpdated => '일정은 저장되었지만 이 기기의 알림을 업데이트하지 못했습니다.';

  @override
  String eventCompletedWithRecords(String items) {
    return '일정을 완료했습니다: $items';
  }

  @override
  String get eventDelete => '이벤트 삭제';

  @override
  String get eventExpense => '지출';

  @override
  String get eventIncome => '수입';

  @override
  String get eventRefresh => '추천 이벤트 업데이트';

  @override
  String get eventRefreshFailed => '추천 이벤트를 업데이트하지 못했습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String eventRefreshFailedSummary(int successful, int attempted, int failed) {
    return '업데이트 미완료: $attempted개 소스 중 $successful개 성공, $failed개 실패했습니다. 잠시 후 다시 시도해 주세요.';
  }

  @override
  String get eventRefreshRunning => '추천 이벤트를 업데이트하고 있습니다. 잠시 후 다시 확인해 주세요.';

  @override
  String get eventRefreshSucceeded => '추천 이벤트를 업데이트했습니다.';

  @override
  String eventRefreshSucceededSummary(int successful, int attempted, int failed) {
    return '업데이트 완료: $attempted개 소스 중 $successful개 성공, $failed개 실패했습니다.';
  }

  @override
  String get eventSaved => '✅ 이벤트가 저장되었습니다';

  @override
  String get eventSaveError => '이벤트 이름은 비울 수 없습니다';

  @override
  String get eventSaveFailed => '이벤트를 저장하지 못했습니다. 잠시 후 다시 시도해 주세요';

  @override
  String eventSessionCount(int count) {
    return '총 $count회';
  }

  @override
  String get editorSaved => '저장했습니다.';

  @override
  String get editorSavedOutsideFilter => '저장했습니다. 현재 필터 조건에는 맞지 않습니다.';

  @override
  String get editorSavedRefreshFailed => '목록을 새로고침하지 못했습니다.';

  @override
  String get calendarEditorAdvanced => '고급 설정';

  @override
  String get eventSub => '하위 이벤트';

  @override
  String get findRecommendedEvent => '추천 이벤트 찾기';

  @override
  String get findRecommendedPlace => '추천 장소 찾기';

  @override
  String multiDayEvent(int count) {
    return '연속 $count일';
  }

  @override
  String get noEventsToUpload => '❌ 업로드할 이벤트가 없습니다.';

  @override
  String get pageRecommendEvent => 'pageRecommendEvent';

  @override
  String get personalEvent => '개인 일정';

  @override
  String get recommendEvent => '추천 이벤트';

  @override
  String get recommendEventZero => '현재 추천 이벤트가 없습니다';

  @override
  String get recommendPlaces => '추천 명소';

  @override
  String get recommendPlacesZero => '현재 추천할 장소가 없습니다';

  @override
  String get vendorActiveActivities => '활성 행사';

  @override
  String get vendorActiveAttractions => '활성 명소';

  @override
  String vendorActivityAttractionMix(int activities, int attractions) {
    return '진행 중인 행사 $activities개 · 명소 $attractions개';
  }

  @override
  String get vendorActivityLabel => '행사';

  @override
  String get vendorAllActivities => '전체 등록';

  @override
  String get vendorAllShort => '전체';

  @override
  String get vendorAnalyticsCardClicks => '길찾기 클릭';

  @override
  String get vendorAnalyticsDays => '분석 일수 (0 = 미제공)';

  @override
  String vendorAnalyticsDescription(int days) {
    return '최근 $days일 동안 활동 및 명소와의 상호작용입니다.';
  }

  @override
  String get vendorAnalyticsDislikes => '싫어요';

  @override
  String get vendorAnalyticsEmpty => '공개 콘텐츠에 조회와 반응이 생기면 여기에 성과가 표시됩니다.';

  @override
  String get vendorAnalyticsLikes => '좋아요';

  @override
  String get vendorAnalyticsPageViews => '페이지 조회';

  @override
  String get vendorAnalyticsRegistrationClicks => '신청 클릭';

  @override
  String get vendorAnalyticsSaves => '저장';

  @override
  String get vendorAnalyticsTitle => '성과 분석';

  @override
  String get vendorAttractionLabel => '명소';

  @override
  String get vendorAttractionSubmissionGuideTitle => '더 많은 사람에게 명소 알리기';

  @override
  String get vendorClickThroughRate => '조회 대비 클릭';

  @override
  String get vendorContentMixTitle => '콘텐츠 현황';

  @override
  String get vendorCreateAccountAction => '주최자 계정 만들기';

  @override
  String get vendorRecruitmentHeadline => '참가자의 캘린더에 내 행사를 담아보세요';

  @override
  String get vendorRecruitmentBenefit => '참가자는 관심 행사를 저장하고 일정에 추가한 뒤 주최자 사이트에서 신청할 수 있어요. 기존 신청 시스템을 그대로 사용하세요.';

  @override
  String get vendorRecruitmentReview => '심사를 요청한다고 공개되는 것은 아니에요. 심사는 정보의 완전성을 확인하며 자료 사용 권한을 부여하지 않아요.';

  @override
  String get vendorRecruitmentAfterApproval => '계정 승인 후 로그인하고 제출 센터에서 첫 행사를 추가하세요.';

  @override
  String get vendorListingExampleAction => '등록 예시 보기';

  @override
  String get vendorExampleActivity => '행사 예시 | 주말 수공예 마켓';

  @override
  String get vendorExampleNotice => '로그인 없이 보는 예시예요. 저장하거나 일정에 추가하거나 신청 사이트를 열지 않아요.';

  @override
  String get vendorExampleSave => '행사 저장';

  @override
  String get vendorExampleSaveHint => '관심 있는 행사를 나중에 다시 볼 수 있어요.';

  @override
  String get vendorExampleCalendarHint => '행사 날짜와 시간을 내 일정에 추가할 수 있어요.';

  @override
  String get vendorExampleOriginalSite => '주최자 사이트에서 신청';

  @override
  String get vendorExampleOriginalSiteHint => '주최자가 제공한 링크를 통해 원래 사이트에서 신청할 수 있어요.';

  @override
  String get vendorOpenSubmissionCenter => '제출 센터로 이동';

  @override
  String get vendorCreateAccountDescription => '계정을 만들면 사용자가 행사와 명소를 캘린더에 추가하고, 길찾기를 열고, 저장한 뒤 제공된 외부 신청 링크로 이동할 수 있습니다. 정보 수정과 반응 확인도 가능합니다.';

  @override
  String get vendorCreateAccountTitle => '행사 주최자인가요?';

  @override
  String get vendorDashboardLoadFailed => '주최자 정보를 불러오지 못했.uc2b5니다.';

  @override
  String get vendorDashboardSubtitle => '등록과 심사를 관리하고 조회, 저장, 길찾기 및 외부 신청 링크 클릭 성과로 콘텐츠를 개선하세요.';

  @override
  String get vendorDashboardTitle => '주최자 작업 공간';

  @override
  String get vendorManageActivities => '행사 관리';

  @override
  String get vendorManageAttractions => '명소 관리';

  @override
  String get vendorMineShort => '내 것';

  @override
  String get vendorMySubmissions => '내 등록';

  @override
  String get vendorNextStepClickMessage => '소개 문구, 주요 특징과 이미지를 보완해 클릭할 이유를 알려 주세요.';

  @override
  String get vendorNextStepClickTitle => '조회를 관심으로 바꾸세요';

  @override
  String get vendorNextStepExposureMessage => '명확한 이름, 대표 이미지와 도시 정보는 콘텐츠를 더 쉽게 찾고 이해하게 합니다.';

  @override
  String get vendorNextStepExposureTitle => '분명한 첫인상을 만드세요';

  @override
  String get vendorNextStepFirstMessage => '정확한 날짜, 장소, 이미지와 신청 링크가 있는 행사부터 시작하세요.';

  @override
  String get vendorNextStepFirstTitle => '첫 콘텐츠를 등록하세요';

  @override
  String get vendorNextStepGrowingMessage => '날짜와 이용 가능 정보를 최신으로 유지하고 전환율을 다음 등록 개선에 활용하세요.';

  @override
  String get vendorNextStepGrowingTitle => '콘텐츠가 행동을 만들고 있습니다';

  @override
  String get vendorNextStepRegistrationMessage => '신청 URL이 유효하고 신청 방법과 안내가 명확한지 확인하세요.';

  @override
  String get vendorNextStepRegistrationTitle => '신청을 더 쉽게 만드세요';

  @override
  String get vendorNextStepReviewMessage => '여기에서 결과를 확인할 수 있으며 승인되면 일정을 계획하는 모든 사용자에게 공개됩니다.';

  @override
  String get vendorNextStepReviewTitle => '등록 내용을 검토 중입니다';

  @override
  String vendorPendingReviewCount(int count) {
    return '검토 대기 중인 등록 $count건';
  }

  @override
  String get vendorPendingReviewHint => '검토 상태를 여기에서 확인할 수 있으며 승인 후 모든 사용자에게 공개됩니다.';

  @override
  String vendorPositiveActions(int count) {
    return '저장 및 좋아요 $count회';
  }

  @override
  String vendorPublishedPendingMix(int published, int pending) {
    return '공개 $published개 · 검토 대기 $pending개';
  }

  @override
  String get vendorQualityCity => '도시';

  @override
  String get vendorQualityDate => '날짜';

  @override
  String get vendorQualityDescription => '설명';

  @override
  String get vendorQualityLink => '신청 링크';

  @override
  String get vendorQualityLocation => '장소';

  @override
  String get vendorQualityName => '제목';

  @override
  String vendorQualityProgress(int count, int total) {
    return '게시물 완성도: $count/$total';
  }

  @override
  String vendorQuarterlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '분기 NT\$$priceString';
  }

  @override
  String get vendorRecentSubmissionsEmpty => '아직 게시물이 없습니다. 첫 행사나 명소를 추가하세요.';

  @override
  String get vendorRecentSubmissionsTitle => '최근 게시물';

  @override
  String get vendorRegistrationAnalytics => '조회, 저장, 길찾기 및 외부 신청 링크 클릭 확인';

  @override
  String get vendorRegistrationDescription => '단순한 정보 등록이 아닙니다. 사용자가 행사와 명소를 캘린더에 추가하고, 길찾기를 열고, 저장한 뒤 외부 신청 페이지로 이동할 수 있습니다.';

  @override
  String get vendorRegistrationFreeStart => '무료 주최자 요금제로 시작';

  @override
  String get vendorRegistrationRate => '클릭 대비 신청';

  @override
  String get vendorRegistrationTitle => '주최자 계정';

  @override
  String get vendorSubmissionBenefitManage => '정보 직접 관리';

  @override
  String get vendorSubmissionBenefitReach => '사용자의 일정 계획에 연결';

  @override
  String get vendorSubmissionBenefitReview => '명확한 심사 상태';

  @override
  String get vendorSubmissionDescription => '일정을 계획하는 사용자에게 행사와 명소를 알리고, 공개 후에도 작성자가 관리할 수 있습니다.';

  @override
  String get vendorSubmissionGuideDescription => '정확한 날짜, 장소, 주최자, 신청 URL을 입력하세요. 심사 후 공개되며 수정하면 다시 심사를 받습니다.';

  @override
  String get vendorSubmissionGuideTitle => '더 많은 사람이 행사를 발견하게 하세요';

  @override
  String get vendorSubmissionTitle => '등록 센터';

  @override
  String get vendorSubmitActivity => '행사 등록';

  @override
  String get vendorSubmitAttraction => '명소 등록';

  @override
  String get vendorSubmitShort => '등록';

  @override
  String get vendorUntitledSubmission => '제목 없는 게시물';

  @override
  String viewRemainingRecommendations(int count) {
    return '추천 $count개 더 보기';
  }

  @override
  String get weekendEvent => '주말 행사';

  @override
  String get city => '도시';

  @override
  String get country => '국가';

  @override
  String get countryAustralia => '호주';

  @override
  String get countryCanada => '캐나다';

  @override
  String get countryChina => '중국';

  @override
  String get countryFrance => '프랑스';

  @override
  String get countryGermany => '독일';

  @override
  String get countryHongKong => '홍콩';

  @override
  String get countryIndia => '인도';

  @override
  String get countryIndonesia => '인도네시아';

  @override
  String get countryItaly => '이탈리아';

  @override
  String get countryJapan => '일본';

  @override
  String get countryMacau => '마카오';

  @override
  String get countryMalaysia => '말레이시아';

  @override
  String get countryNetherlands => '네덜란드';

  @override
  String get countryNewZealand => '뉴질랜드';

  @override
  String get countryPhilippines => '필리핀';

  @override
  String get countrySingapore => '싱가포르';

  @override
  String get countrySouthKorea => '대한민국';

  @override
  String get countrySpain => '스페인';

  @override
  String get countrySwitzerland => '스위스';

  @override
  String get countryTaiwan => '대만';

  @override
  String get countryThailand => '태국';

  @override
  String get countryUnitedArabEmirates => '아랍에미리트';

  @override
  String get countryUnitedKingdom => '영국';

  @override
  String get countryUnitedStates => '미국';

  @override
  String get countryVietnam => '베트남';

  @override
  String get excelColumnHeaderCity => '도시';

  @override
  String get excelColumnHeaderLocation => '위치____________________';

  @override
  String get location => '장소';

  @override
  String get mapCoordinateBackfill => '지도 좌표 채우기';

  @override
  String get mapCoordinateBackfillFailed => '지도 좌표를 채울 수 없습니다. 나중에 다시 시도해 주세요.';

  @override
  String mapCoordinateBackfillResult(int saved, int remaining, String coverage) {
    return '$saved개 저장, $remaining개 남음, 적용률 $coverage%.';
  }

  @override
  String get openMap => '내비게이션';

  @override
  String get openEventLink => '링크 열기';

  @override
  String get selectCity => '도시 선택';

  @override
  String get switchToMap => '지도로 전환';

  @override
  String get weatherClear => '맑음';

  @override
  String get weatherDrizzle => '이슬비';

  @override
  String get weatherForecast => '일기 예보';

  @override
  String get weatherMaximum => '최고';

  @override
  String get weatherMinimum => '최저';

  @override
  String get weatherMist => '안개';

  @override
  String get weatherRain => '비';

  @override
  String get weatherSnow => '눈';

  @override
  String get weatherTemperature => '기온';

  @override
  String get weatherThunderstorm => '뇌우';

  @override
  String get eventMemory => '추억';

  @override
  String get memoryAdd => '추억 추가';

  @override
  String get addRecordToMemoryHint => '추억에 기록 추가';

  @override
  String get expandToAddRecordHint => '펼쳐서 기록 추가';

  @override
  String get memoryAddError => '추억을 다시 추가하시겠습니까';

  @override
  String get calendarMemoryOverwriteTitle => '기존 추억을 덮어쓸까요?';

  @override
  String get calendarMemoryCreateAction => '추억 추가';

  @override
  String get calendarMemoryOverwriteAction => '추억 덮어쓰기';

  @override
  String get calendarMemorySourceUnchanged => '원래 일정을 변경하거나 완료로 표시하지 않아요.';

  @override
  String get calendarMemoryOverwriteDetails => '일정의 이름, 날짜와 시간, 장소, 설명, 태그, 사진, 링크와 선택한 날짜의 하위 일정으로 기존 추억의 해당 내용을 바꿉니다. 이 항목을 추억에서 편집한 내용은 덮어써요.';

  @override
  String get calendarMemoryLookupFailed => '이 일정이 이미 추억에 추가되었는지 확인하지 못했어요. 저장하지 않았습니다.';

  @override
  String get calendarMemoryUpdated => '추억을 업데이트했어요.';

  @override
  String get memoryAddOk => '✅ 추억이 추가되었습니다';

  @override
  String memoryCountForDay(int count) {
    return '추억 $count개';
  }

  @override
  String memoryCountForMonth(int count) {
    return '이번 달 $count개';
  }

  @override
  String memoryJourneySummary(int memoryCount, int dayCount, int cityCount) {
    return '불러온 추억 $memoryCount개 · $dayCount일 · $cityCount개 도시';
  }

  @override
  String get memoryTrace => '추억의 회랑';

  @override
  String get memoryTraceZero => '어서 추억을 추가해봐요!';

  @override
  String get memoryNoFilterResults => '조건에 맞는 추억이 없어요.';

  @override
  String get memoryMapCities => '도시별 추억';

  @override
  String get memoryMapNoCities => '조건에 맞는 도시가 없어요. 검색어나 날짜를 바꿔 보세요.';

  @override
  String get memoryNextPageFailed => '다음 페이지를 불러오지 못했어요.';

  @override
  String get memoryNoPhoto => '첨부된 사진이 없어요';

  @override
  String get memoryPhotoAdd => '사진 추가';

  @override
  String get memoryPhotoReplace => '사진 바꾸기';

  @override
  String get memoryPhotoRemove => '사진 제거';

  @override
  String get memoryPhotoPreviewTitle => '새 사진 미리보기';

  @override
  String get memoryPhotoUse => '이 사진 사용';

  @override
  String get memoryPhotoReadFailed => '이 사진을 읽을 수 없습니다.';

  @override
  String get memoryPhotoMissingOriginal => '원본 사진이 로드되지 않았습니다. 사진을 유지하려면 추억을 다시 열고 저장하세요.';

  @override
  String get accountAlreadyExists => '계정이 이미 존재합니다';

  @override
  String get accountCreate => '만들기';

  @override
  String get changeAccountImage => '계정 이미지 변경';

  @override
  String get createAccountingAccount => '가계부 계정 추가';

  @override
  String get createPointsAccount => '포인트 계정 추가';

  @override
  String get accountDefault => '기본';

  @override
  String accountDeleteConfirmation(String name) {
    return '$name을(를) 삭제할까요?';
  }

  @override
  String get accountingSpeechHint => '예: 금액 추가/차감';

  @override
  String get accountingSpeechExample => '눌러서 말하세요. 예: 점심 지출 120, 급여 수입 30,000';

  @override
  String get accountListEmpty => '아직 계정이 없습니다. 계정을 만든 후 선택해 주세요.';

  @override
  String get ledgerAccountOverviewEmpty => '이 카테고리에 아직 내 계정이 없습니다.';

  @override
  String get ledgerAccountSearchEmpty => '검색 결과가 없습니다. 다른 검색어를 입력해 보세요.';

  @override
  String get accountListLoadFailed => '계정 목록을 불러오지 못했습니다. 잠시 후 다시 시도해 주세요';

  @override
  String get ledgerQuickAccountMissing => '이 계정을 찾을 수 없습니다. 계정을 다시 선택해 주세요.';

  @override
  String get memoryExportCloudScope => '오늘 기준 29일 전부터 2년 후까지의 클라우드 추억을 내보냅니다.';

  @override
  String get memoryExportDeviceScope => '현재 계정이 이 기기에서 접근할 수 있는 모든 추억을 날짜 제한 없이 내보냅니다.';

  @override
  String get memoryExportFiltersIgnored => '현재 검색어, 도시, 날짜 필터는 적용되지 않습니다.';

  @override
  String get memoryExportNotBackup => '이 Excel 파일은 전체 백업이 아닙니다.';

  @override
  String get memoryExportEmpty => '내보낼 추억이 없습니다.';

  @override
  String get accountMaster => '그룹';

  @override
  String get accountName => '계정 이름';

  @override
  String get accountNew => '새 계정';

  @override
  String get accountPersonal => '개인의';

  @override
  String get accountProject => '여행';

  @override
  String get accountRecords => '가계부 기록';

  @override
  String get accountSwitchCurrency => '통화 전환';

  @override
  String get currencyLabel => '통화';

  @override
  String get editRecord => '내역 편집';

  @override
  String get homeInsightConnectAccounts => '수입·지출과 포인트 계정을 선택하면 일정 완료 시 한 번에 정리할 수 있습니다.';

  @override
  String get quickAddAccounting => '빠른 수입·지출 기록';

  @override
  String get recordAllCategories => '전체 분류';

  @override
  String get recordCategoryArts => '예술';

  @override
  String get recordCategoryBonus => '상여금';

  @override
  String get recordCategoryClothing => '의류';

  @override
  String get recordCategoryEducation => '교육';

  @override
  String get recordCategoryEntertainment => '여가';

  @override
  String get recordCategoryFitness => '체력';

  @override
  String get recordCategoryFood => '식비';

  @override
  String get recordCategoryHousing => '주거';

  @override
  String get recordCategoryIntelligence => '지성';

  @override
  String get recordCategoryInvestmentIncome => '투자 수익';

  @override
  String get recordCategoryOtherIncome => '기타 수입';

  @override
  String get recordCategoryRefund => '환불';

  @override
  String get recordCategoryReserved => '보존 항목';

  @override
  String get recordCategorySalary => '급여';

  @override
  String get recordCategoryTransportation => '교통';

  @override
  String get recordCategoryUncategorized => '미분류';

  @override
  String get recordCategoryVirtue => '덕성';

  @override
  String get recordDate => '날짜';

  @override
  String get ledgerSummaryTitle => '기간 요약';

  @override
  String get ledgerSummaryScope => '소계는 불러온 페이지뿐 아니라 조건에 맞는 모든 기록을 포함합니다.';

  @override
  String get ledgerUndated => '날짜 없음';

  @override
  String get recordNetChange => '순변동';

  @override
  String get recordPleaseConfirm => '확인해 주세요';

  @override
  String get tapToEditRecordHint => '탭하여 내역 편집';

  @override
  String get recordPrimaryCategory => '1차 분류';

  @override
  String get recordSearchHint => '설명 또는 하위 분류 검색';

  @override
  String get recordSecondaryCategory => '2차 분류(선택)';

  @override
  String get recordSubmit => '제출';

  @override
  String get recordTime => '시간';

  @override
  String get recordValue => '값';

  @override
  String get selectAccount => '계정 선택';

  @override
  String get todayIncomeExpense => '오늘의 수입과 지출';

  @override
  String get eventPointDecrease => '감점';

  @override
  String get eventPointIncrease => '가점';

  @override
  String get pointGroup => '그룹';

  @override
  String get pointsRecord => '포인트 기록';

  @override
  String get pointsSpeechHint => '예: 포인트 추가/차감';

  @override
  String get pointsSpeechExample => '눌러서 말하세요. 예: 운동 10점 추가, 지각 2점 차감';

  @override
  String get pointsUnit => '포인트';

  @override
  String get quickAddPoints => '빠른 포인트 기록';

  @override
  String get todayPoints => '오늘의 핵심 포인트';

  @override
  String get totalPoints => '총 포인트';

  @override
  String get activeQuestion => '사용 중';

  @override
  String get addQuestion => '문제 추가';

  @override
  String get adminQuestionBank => '관리자 문제 은행';

  @override
  String get allQuestionStatuses => '모든 상태';

  @override
  String get completedGrammarQuestion => '정답이 포함된 완성된 문제(예: We are young)';

  @override
  String get customQuestionGroup => '+ 새 카테고리 만들기';

  @override
  String get deactivateQuestion => '문제 비활성화';

  @override
  String get duplicateQuestion => '같은 문제와 정답이 선택한 문제 그룹에 이미 있습니다.';

  @override
  String get editQuestion => '문제 수정';

  @override
  String get game => '게임';

  @override
  String get gameFailed => '실패';

  @override
  String get gameContinue => '이어서 플레이';

  @override
  String get gameChoose => '게임 선택';

  @override
  String get gameManagement => '문제 은행 및 레벨 관리';

  @override
  String get gameProgressNote => '플레이 노트';

  @override
  String get gameResumeUnknown => '이전 기록에는 문제 은행 정보가 없습니다. 게임, 문제 은행, 레벨을 선택해 주세요.';

  @override
  String get gameSelectionExpired => '저장된 선택을 사용할 수 없습니다. 게임, 문제 은행, 레벨을 다시 선택해 주세요.';

  @override
  String get gameBankNotDownloaded => '이 문제 은행은 기기에 다운로드되지 않았습니다.';

  @override
  String get gameBankNoPlayable => '이 레벨에서 플레이할 수 있는 문제가 없습니다.';

  @override
  String get gameBankReadFailed => '문제 은행을 읽을 수 없습니다. 기존 선택을 유지한 채 다시 시도할 수 있습니다.';

  @override
  String get gameLevel => '레벨';

  @override
  String get gameRoundTryAgain => '다시 도전';

  @override
  String get gameRoundBackToLevels => '레벨 선택으로 돌아가기';

  @override
  String get gameRoundBonus => '보너스 도전';

  @override
  String get gameRoundPracticeOnly => '오프라인 연습 · 정식 진행도에 반영되지 않음';

  @override
  String get gameLevelPickerTitle => '레벨 선택';

  @override
  String get gameLevelBuiltIn => '기본 레벨';

  @override
  String get gameLevelCurrent => '현재 선택';

  @override
  String get gameLevelLastPlayed => '마지막 플레이';

  @override
  String get gameLevelLocked => '잠김';

  @override
  String get gameLevelPassed => '클리어';

  @override
  String get gameLevelCheckOnStart => '시작할 때 문제 확인';

  @override
  String get gameLevelPlayable => '플레이 가능';

  @override
  String get gameNoRecords => '게임 기록이 없습니다';

  @override
  String get gameUnlockedLevels => '잠금 해제된 레벨';

  @override
  String get gameHistoryAttempts => '플레이 횟수';

  @override
  String get gameHistoryPasses => '클리어 횟수';

  @override
  String get gameHistoryBest => '최고 점수';

  @override
  String get gameHistoryScope => '아래에 불러온 기록만 집계하며 오프라인 연습은 포함하지 않습니다.';

  @override
  String get gameHistoryTitle => '플레이 기록';

  @override
  String get gameHistoryUnknownDate => '날짜 기록 없음';

  @override
  String get gameHistoryAppendFailed => '이전 기록을 불러오지 못했습니다.';

  @override
  String get gamePassed => '통과!';

  @override
  String get puzzleChallengePrompt => '추가 언어 도전에 참여하시겠어요?';

  @override
  String gameProgressSummary(int passed, int total) {
    return '$total개 중 $passed개 레벨 통과';
  }

  @override
  String gameRecentBestScore(String score) {
    return '최근 최고 $score';
  }

  @override
  String gameRecentPracticeSummary(int attempts, int passed) {
    return '최근 $attempts회 연습, $passed회 통과';
  }

  @override
  String get gameScore => '점수';

  @override
  String gameScoreValue(num score) {
    return '점수: $score';
  }

  @override
  String get gameStart => '시작';

  @override
  String gameTitleScore(String game, num score) {
    return '$game ($score/100)';
  }

  @override
  String get grammarAnswerMustAppear => '빈칸을 자동으로 만들 수 있도록 완성된 문제에 정답을 포함하세요.';

  @override
  String get grammarBaseWord => '기본 단어(예: head)';

  @override
  String get grammarQuestionHelp => '일반 문법 문제는 We are young 같은 완성된 문장을 입력하면 are가 자동으로 빈칸이 됩니다. plural 카테고리는 head와 heads만 입력하세요.';

  @override
  String get inactiveQuestion => '비활성';

  @override
  String get japaneseTranslationQuestionHelp => '문제에는 일본어, 정답에는 번역을 입력하세요. 같은 그룹에 3문제 이상 만드세요.';

  @override
  String get koreanTranslationQuestionHelp => '문제에는 한국어, 정답에는 번역을 입력하세요. 같은 그룹에 3문제 이상 만드세요.';

  @override
  String get leaveGameConfirmation => '게임을 종료하고 이전 페이지로 돌아가시겠습니까?';

  @override
  String get gameExitTitle => '이번 판을 나갈까요?';

  @override
  String get gameExitKeepPlaying => '계속하기';

  @override
  String get gameExitLeave => '이번 판 나가기';

  @override
  String get gameExitRestartNotice => '이 판은 이어서 할 수 없어요. 다음에는 레벨 처음부터 시작합니다.';

  @override
  String get gameExitScoreUnavailable => '이번 판 점수: —';

  @override
  String gameExitRoundScore(num score) {
    return '이번 판 점수: $score';
  }

  @override
  String get localQuestionBankOnly => '기기 모드에서는 이 기기의 개인 문제 은행만 사용할 수 있으며 관리자 문제 은행은 사용할 수 없습니다.';

  @override
  String get monominoGameTitle => '모노미노 게임';

  @override
  String get myQuestionBank => '내 문제 은행';

  @override
  String get myQuestionBankEmpty => '이 레벨에서 사용할 수 있는 문제가 없습니다. 먼저 문제를 추가하세요.';

  @override
  String get myQuestions => '내 문제 보기';

  @override
  String get questionSearchGuidance => '먼저 검색하세요. 결과가 없으면 문제를 추가할 수 있습니다';

  @override
  String get jumpToScheduleSection => '예정 일정 영역으로 이동';

  @override
  String get jumpToAccountingSection => '가계부 영역으로 이동';

  @override
  String get jumpToPointsSection => '포인트 영역으로 이동';

  @override
  String get newQuestionGroup => '새 카테고리 이름';

  @override
  String get noMyQuestions => '이 게임에 추가한 문제가 아직 없습니다.';

  @override
  String get polyominoGameTitle => '폴리오미노 게임';

  @override
  String get puzzleMapTitle => '지도 퍼즐';

  @override
  String get question => '문제';

  @override
  String get questionAdded => '문제가 내 문제 은행에 추가되었습니다';

  @override
  String get questionBank => '문제 은행';

  @override
  String get questionBankInsufficient => '선택한 문제 은행에 이 레벨에서 사용할 문제가 부족합니다.';

  @override
  String get questionDeactivated => '문제가 비활성화되었습니다.';

  @override
  String get questionDeleted => '문제가 삭제되었습니다';

  @override
  String get questionExample => '문제 예시';

  @override
  String get questionGroup => '문제 그룹';

  @override
  String get questionGroupLevelNumber => '카테고리 뒤의 level 숫자(비워 두면 1)';

  @override
  String get questionGroupLevelRange => 'level 숫자는 1에서 30 사이여야 합니다.';

  @override
  String get questionHasAnswersDeleteBlocked => '이 문제에는 답변 기록이 있어 삭제할 수 없습니다. 대신 비활성화할 수 있습니다.';

  @override
  String get questionReactivated => '문제가 다시 활성화되었습니다.';

  @override
  String get questionStatus => '문제 상태';

  @override
  String get questionNotebookAnswers => '정답 펼치기 또는 접기';

  @override
  String questionNotebookLevel(int level) {
    return '레벨 $level에서 열었어요 · 모든 레벨을 표시합니다';
  }

  @override
  String get questionDraftPreview => '초안 미리보기';

  @override
  String get questionDraftPreviewEmpty => '문제나 답을 입력하면 미리보기가 표시됩니다.';

  @override
  String get questionEditorExamples => '작성 도움말과 예시';

  @override
  String get questionEditorOptionalFeedback => '선택 입력: 피드백';

  @override
  String questionEditorEntryLevel(int level) {
    return '레벨 $level에서 열었어요';
  }

  @override
  String get questionNotebookAllGroups => '모든 분류';

  @override
  String get questionNotebookNoMatches => '조건에 맞는 문제가 없습니다';

  @override
  String get questionNotebookAppendFailed => '다음 페이지를 불러오지 못했습니다.';

  @override
  String get questionStatusUpdateFailed => '문제 상태를 업데이트하지 못했습니다. 다시 시도하세요.';

  @override
  String get questionUpdated => '문제가 수정되었습니다';

  @override
  String get reactivateQuestion => '문제 다시 활성화';

  @override
  String get recordCategorySocial => '사회성';

  @override
  String get translationAdventureTitle => '번역 단어 모험';

  @override
  String get scratchGameTitle => '블록 명령';

  @override
  String get scratchMazeTitle => '블록 미로';

  @override
  String get sentenceOrWord => '완성된 단어 또는 올바른 문장';

  @override
  String get sentenceQuestionHelp => 'mother 또는 I love apples와 같이 완성된 단어나 올바른 문장만 입력하세요. 재배열 형식으로 자동 변환됩니다.';

  @override
  String get socialTitle => '사회성';

  @override
  String get speakingQuestionHelp => '사용자가 소리 내어 읽을 단어나 문장을 입력하세요. 예: Nice to meet you.';

  @override
  String get threeQuestionsRequired => '현재 레벨에서 사용할 수 있는 문제가 전체 문제 은행에 3개 이상 필요합니다.';

  @override
  String get translationQuestionHelp => '문제에는 원문, 정답에는 번역을 입력하세요. 같은 그룹에 3문제 이상 만들어야 오답 두 개를 생성할 수 있습니다.';

  @override
  String get translationTitle => '번역';

  @override
  String get wordSearchQuestionHelp => '문제에는 영어 단어, 정답에는 뜻을 입력하세요. 예: apple／사과.';

  @override
  String get wordSentenceBuilderTitle => '단어와 문장 만들기';

  @override
  String get adminUserExistingPlans => '기존 사용자 요금 버전';

  @override
  String get adminVendorExistingPlans => '기존 요금 버전';

  @override
  String get businessHours => '영업시간';

  @override
  String get businessPlan => '비즈니스 플랜';

  @override
  String get dataCleanupLocalExplanation => '기기 데이터는 무제한입니다. 이 기기의 모든 개인 데이터를 삭제할 수 있습니다.';

  @override
  String get planTitle => '계획 제목';

  @override
  String get selectTemplate => '템플릿 선택';

  @override
  String get untitledPlan => '제목 없는 계획';

  @override
  String vendorCurrentPlan(String plan) {
    return '현재 요금제: $plan';
  }

  @override
  String get vendorPlanAnalyticsUnavailable => '이 요금제에는 성과 통계가 제공되지 않습니다';

  @override
  String vendorPlanAnalyticsDays(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '최근 $countString일 분석';
  }

  @override
  String get vendorPlanCustomName => '맞춤 요금제';

  @override
  String get vendorPlanFreeName => '무료 요금제';

  @override
  String get vendorPlanGrowthName => '성장 요금제';

  @override
  String get vendorPlanPartnerName => '파트너 요금제';

  @override
  String get vendorViewPlans => '요금제 보기';

  @override
  String get privateFeatureAccessTitle => '개인 기능 접근 권한';

  @override
  String get privateFeatureStockForAdmins => '다른 관리자에게도 주식 기능 허용';

  @override
  String get privateFeatureHandbookForAdmins => '다른 관리자에게도 Mina 수첩 허용';

  @override
  String get privateFeatureAccessDescription => '이 계정만 설정을 변경할 수 있습니다. 다른 관리자는 온라인에서 자신의 수첩만 사용할 수 있습니다.';

  @override
  String get privateFeatureAccessSaveFailed => '권한 설정을 저장하지 못했습니다. 다시 시도해 주세요.';

  @override
  String get stock => '재고';

  @override
  String stockClosingPrice(String value) {
    return '종가: $value';
  }

  @override
  String get stockDashboardTitle => '📊 시장 대시보드';

  @override
  String get stockForeignBuy => '외국인 순매수 순위';

  @override
  String get stockForeignSell => '외국인 순매도 순위';

  @override
  String get stockReadTimeout => '불러오기 시간이 초과되었습니다. 다시 시도해 주세요.';

  @override
  String get stockSourceCloud => '클라우드 데이터';

  @override
  String get stockSourceBackend => '서버 데이터';

  @override
  String get stockLoadFailed => '주식 데이터를 불러오지 못했습니다. 다시 시도해 주세요.';

  @override
  String get stockNet => '순변동';

  @override
  String get stockNoData => '현재 표시할 수 있는 주식 데이터가 없습니다.';

  @override
  String get stockRetry => '최신 데이터 불러오기';

  @override
  String get stockSelectDate => '주식 날짜';

  @override
  String get stockThousandLots => '천 로트';

  @override
  String stockTradingVolume(String value) {
    return '거래량: $value로트';
  }

  @override
  String get stockUpdateFailed => '주식 업데이트에 실패했습니다. 마지막으로 사용 가능한 데이터를 계속 표시합니다.';

  @override
  String get stockUpdateInProgress => '주식 데이터와 모델을 업데이트하고 있습니다. 완료되면 새 결과가 자동으로 표시됩니다.';

  @override
  String get stockUpdateSucceeded => '주식 데이터와 모델 업데이트가 완료되었습니다.';

  @override
  String get feedback => '피드백';

  @override
  String get feedbackContent => '내용';

  @override
  String feedbackProcessedBy(String name, String time) {
    return '$name님이 $time에 처리';
  }

  @override
  String get feedbackPurpose => '목적';

  @override
  String get feedbackRequired => '목적과 내용을 입력하세요.';

  @override
  String feedbackSendFailed(String error) {
    return '피드백을 보낼 수 없습니다: $error';
  }

  @override
  String get feedbackSent => '피드백을 보냈습니다.';

  @override
  String get statusCompleted => '완료';

  @override
  String get statusInProgress => '진행 중';

  @override
  String get statusPending => '미처리';

  @override
  String get acceptLegalTermsRequired => '등록하기 전에 개인정보 처리방침 및 서비스 약관에 동의해 주세요.';

  @override
  String get accountDeletionCancellationPending => '취소 신청이 관리자 확인을 기다리고 있습니다.';

  @override
  String get accountDeletionCancellationSubmitted => '취소 신청을 보냈습니다. 관리자 확인을 기다리고 있습니다.';

  @override
  String get accountDeletionCancelRequest => '신청 취소';

  @override
  String get accountDeletionCompleted => '삭제 요청이 관리자에게 전송되었습니다.';

  @override
  String accountDeletionFailed(Object message) {
    return '계정 삭제 실패: $message';
  }

  @override
  String get accountDeletionPending => '신청 처리 중';

  @override
  String get accountDeletionPendingDescription => '계정 삭제 신청이 관리자 확인을 기다리고 있습니다. 삭제를 원하지 않으면 신청 취소를 요청할 수 있습니다.';

  @override
  String get accountDeletionRequestDescription => '요청이 관리자에게 전송되며, 관리자가 승인한 후 계정과 데이터가 삭제됩니다.';

  @override
  String get accountMenuAccountDeletion => '계정 삭제';

  @override
  String get accountDeletionAdminReviewHint => '계정과 데이터 삭제 요청을 관리자에게 제출합니다.';

  @override
  String get accountMenuDataExport => '데이터 내보내기';

  @override
  String get adminAccountDeletionCancellationConfirmed => '취소를 확인하고 기존 삭제 신청을 제거했습니다.';

  @override
  String get adminAccountDeletionCancellationRequested => '사용자가 계정 삭제 신청 취소를 요청했습니다.';

  @override
  String get adminAccountDeletionCompleted => '계정과 관련 데이터가 삭제되었습니다.';

  @override
  String get adminAccountDeletionConfirmCancellation => '취소 확인';

  @override
  String get agreeToLegalTermsPrefix => '다음을 읽고 동의합니다: ';

  @override
  String dataExportCompleted(Object path) {
    return '데이터 내보내기 완료: $path';
  }

  @override
  String dataExportFailed(Object message) {
    return '데이터 내보내기 실패: $message';
  }

  @override
  String get dataExportIncludedPages => '다운로드 내용: 캘린더, 추억, 회계 기록 및 포인트 기록입니다.';

  @override
  String get dataExportRequestDescription => '개인 데이터를 Excel로 다운로드합니다. 추천 이벤트와 장소는 제외되며, 포함된 데이터는 Excel에서 확인할 수 있습니다.';

  @override
  String get dataExportSummarySheet => '내보내기 요약';

  @override
  String get exportExcel => 'Excel 내보내기';

  @override
  String get exportFailed => '❌ 내보내기에 실패했습니다';

  @override
  String get exportInProgress => '❌ 이전 파일 내보내기가 아직 진행 중입니다.';

  @override
  String get exportSuccess => '✅ 내보내기에 성공했습니다';

  @override
  String get legalDocumentRead => '읽음';

  @override
  String get legalDocumentReadComplete => '읽기를 완료했습니다';

  @override
  String get legalTermsConnector => ' 및 ';

  @override
  String get noEventsToExport => '❌ 내보낼 이벤트가 없습니다';

  @override
  String get notSupportExport => '⚠️ 이 플랫폼은 내보내기를 지원하지 않습니다';

  @override
  String get privacyPolicy => '개인정보 처리방침';

  @override
  String get readLegalTermsRequired => '동의하기 전에 개인정보 처리방침과 서비스 약관을 끝까지 읽어 주세요.';

  @override
  String get requestAccountDeletion => '계정 삭제 요청';

  @override
  String get requestDataExport => '개인 데이터 내보내기 요청';

  @override
  String get termsOfService => '서비스 약관';

  @override
  String get totalIncomeExpense => '총 수지';

  @override
  String get monthlyIncomeExpense => '이번 달 수지';

  @override
  String get monthlyPoints => '이번 달 포인트';

  @override
  String get recordStatistics => '통계';

  @override
  String get viewCharts => '차트 보기';

  @override
  String get cumulativeMonthly => '누적 합계';

  @override
  String get monthlyNet => '월별 순증감';

  @override
  String get lastTwelveMonths => '최근 12개월';

  @override
  String get statisticsPeriodNet => '기간 순합계';

  @override
  String get statisticsAccountTotal => '계정 전체 합계';

  @override
  String get statisticsTapMonth => '월을 선택하면 수치를 볼 수 있습니다';

  @override
  String get invalidEventDateRange => '종료일은 시작일보다 빠를 수 없습니다.';

  @override
  String get eventScheduleDateUnset => '날짜 미설정';

  @override
  String get eventScheduleTimeUnset => '시간 미설정';

  @override
  String get eventScheduleCrossDay => '날짜를 넘김';

  @override
  String eventScheduleTimeAligned(String time) {
    return '종료 시간 $time이 시작보다 빨라 시작 시간으로 맞췄습니다.';
  }

  @override
  String get activityPerformance => '활동 성과';

  @override
  String get attractionPerformance => '명소 성과';

  @override
  String get viewPerformance => '성과 보기';

  @override
  String get personalActivityPerformanceHint => '내가 등록한 활동의 성과';

  @override
  String get personalActivityPerformanceTitle => '내 활동 성과';

  @override
  String get personalAttractionPerformanceHint => '내가 등록한 명소의 성과';

  @override
  String get personalAttractionPerformanceTitle => '내 명소 성과';

  @override
  String get performanceActive => '기간 미종료';

  @override
  String get performanceExpiryMonth => '종료 월';

  @override
  String get performanceOverview => '반응 요약';

  @override
  String get performanceContents => '콘텐츠 상세';

  @override
  String get performancePeriodHint => '월을 선택하면 해당 월에 종료되는 콘텐츠만 표시합니다. 미종료를 선택하면 월 선택을 지우고 모든 미종료 콘텐츠를 표시합니다. 수치는 누적 합계입니다.';

  @override
  String get performanceNoExpiry => '종료일 미설정';

  @override
  String get performanceSearchHint => '이름 또는 도시';

  @override
  String get performanceHideZeroHint => '통계 데이터가 없는 콘텐츠는 표시하지 않습니다.';

  @override
  String get performanceTimeout => '요청 시간이 초과되었습니다. 다시 시도하거나 검색 범위를 좁혀 주세요.';

  @override
  String get statisticsNoData => '표시할 데이터가 없습니다';

  @override
  String get performanceMetricShareHint => '비중: 이 항목 / 필터 합계';

  @override
  String performanceMetricShareLabel(String metric) {
    return '$metric: 이 항목 / 필터 합계';
  }

  @override
  String get performanceMetricShareExplanation => '분자는 이 항목의 수치이며, 분모는 현재 월 필터와 검색 조건에 해당하는 같은 지표의 합계입니다. 예를 들어 25/100은 25%입니다. 순 방문자 수가 아닙니다.';

  @override
  String get recommendationReport => '콘텐츠 신고';

  @override
  String get recommendationReportCopyright => '저작권 침해';

  @override
  String get recommendationReportInappropriate => '부적절한 콘텐츠';

  @override
  String get recommendationBlockAuthor => '작성자 차단';

  @override
  String get recommendationBlockExplanation => '이 작성자의 추천 콘텐츠를 숨깁니다. 계정 보안에서 해제할 수 있습니다.';

  @override
  String get recommendationReportExplanation => '신고하면 관리자가 다시 검토할 때까지 이 게시물이 일시적으로 비공개됩니다.';

  @override
  String get recommendationModerationFailed => '처리할 수 없습니다. 다시 시도하세요.';

  @override
  String get recommendationAuthorBlocked => '작성자를 차단했습니다.';

  @override
  String get recommendationReportSent => '신고가 접수되었습니다. 검토 전까지 게시물이 비공개됩니다.';

  @override
  String get recommendationReports => '콘텐츠 신고 목록';

  @override
  String get recommendationBlockedAuthors => '차단한 작성자';

  @override
  String get recommendationSubmissionRightsReminder => '본문, 표지 및 하위 행사에는 직접 만들었거나 공개 사용 허락을 받은 자료만 사용하세요. 출처 표기나 원본 링크가 허락을 대신하지는 않습니다. 심사는 제출 정보가 갖춰졌는지 확인하며, 사용 허락을 확인하는 절차는 아닙니다.';

  @override
  String get recommendationAuthorUnpublish => '비공개로 전환';

  @override
  String get recommendationAuthorUnpublishHint => '게시물은 삭제되지 않으며 공개 추천 목록에서만 내려갑니다. 다시 공개하려면 관리자 검토가 필요합니다.';

  @override
  String get recommendationAuthorUnpublished => '게시물을 비공개로 전환했습니다.';

  @override
  String get recommendationAuthorUnpublishFailed => '게시물을 비공개로 전환하지 못했습니다. 다시 시도하세요.';

  @override
  String get recommendationPrivateSubmissionHint => '이 게시물은 일반 사용자에게 공개되지 않습니다.';

  @override
  String get recommendationDismissReport => '신고 종결';

  @override
  String get recommendationUnblock => '차단 해제';

  @override
  String get recommendationReusePermission => '재사용 허가';

  @override
  String get recommendationReuseHelp => '게시 전에 재사용 근거와 출처 표기를 기록하세요. 콘텐츠 심사는 별도로 진행합니다.';

  @override
  String get recommendationReuseEvidence => '출처와 허가 또는 사실만 정리한 근거';

  @override
  String get recommendationReuseCredit => '독자에게 표시할 출처';

  @override
  String get recommendationReuseApprovalRequired => '공개하기 전에 이 콘텐츠의 재이용 허가를 확인하세요.';

  @override
  String get recommendationReuseRequired => '필수';

  @override
  String get recommendationRevokeReuse => '재사용 권한 취소';

  @override
  String get recommendationPostingSuspended => '현재 게시할 수 없습니다. 관리자에게 문의하세요.';

  @override
  String get recommendationPostingSuspensions => '게시 제한 목록';

  @override
  String get recommendationSuspendPosting => '게시 제한';

  @override
  String get recommendationRestorePosting => '게시 권한 복원';

  @override
  String get recommendationKeepUnpublished => '비공개 유지';

  @override
  String get recommendationRepublish => '다시 공개';

  @override
  String get recommendationManualReviewExplanation => '일반 심사로 전환하기 전에 본문, 표지, 하위 행사를 삭제하세요. 기본 정보와 원본 링크만 남으며 저장 후에도 비공개입니다. 자료를 유지하려면 재이용 심사를 계속하세요.';

  @override
  String get recommendationManualReviewCleanDraftRequired => '일반 심사로 전환하려면 본문, 표지, 하위 행사를 삭제하거나 재이용 심사를 계속하세요.';

  @override
  String get recommendationKeepReuseReview => '재사용 심사 유지';

  @override
  String get recommendationManualReview => '일반 심사로 전환';

  @override
  String get puzzleMapCredits => '지도 출처와 라이선스';

  @override
  String get puzzleMapChanges => 'Life Pilot은 원본을 PNG로 변환하고 출처를 추가했으며 게임에서 퍼즐 조각으로 나눕니다. 수정본에도 동일한 라이선스가 적용됩니다.';

  @override
  String get puzzleMapOriginal => 'Wikimedia Commons 원본 보기';

  @override
  String get puzzleMapDownload => '수정한 PNG 다운로드';

  @override
  String get puzzleMapDownloadFailed => '지도를 내보낼 수 없습니다.';

  @override
  String get recommendationAlreadyReported => '이미 이 게시물을 신고했습니다.';

  @override
  String get recommendationReviewLoadMore => '다음 신고 불러오기';

  @override
  String get recommendationReviewVersionChanged => '내용이 변경되었습니다. 신고는 검토 대기 상태입니다. 최신 내용을 확인한 뒤 공개 여부를 결정해 주세요.';

  @override
  String get recommendationMaterialsReviewHint => '본문, 표지, 하위 행사 정보가 갖춰졌는지 확인하세요. 심사는 권리 인증이 아니며, 재이용 허락이 필요한 경우 게시 전에 근거를 기록해야 합니다.';

  @override
  String recommendationReviewSource(String value) {
    return '출처: $value';
  }

  @override
  String get recommendationReviewNoImportSource => '가져온 콘텐츠로 표시되지 않음';

  @override
  String recommendationReviewCredit(String value) {
    return '공개 출처 표기: $value';
  }

  @override
  String get recommendationReviewCreditMissing => '기록 없음';

  @override
  String get recommendationReviewSourceHint => '게시 전에 출처와 표기가 일치하는지 확인하세요. 출처 표기는 허락을 대신하지 않습니다.';

  @override
  String get recommendationReviewSourceUnavailable => '이번 심사에서는 출처와 표기 정보를 확인할 수 없습니다.';

  @override
  String recommendationReviewAcquisition(String value) {
    return '출처 취득 상태: $value';
  }

  @override
  String get recommendationReviewAcquisitionVerified => '취득 승인됨. 공개 재이용 허락은 아님';

  @override
  String get recommendationReviewAcquisitionProvisional => '임시 허용. 취득 및 임시 저장 근거 미확인';

  @override
  String get recommendationReviewAcquisitionNotAllowed => '현재 취득 미승인 또는 출처 비활성화';

  @override
  String get recommendationReviewAcquisitionUnknown => '상태를 확인할 수 없음';

  @override
  String get eventRefreshSourceResults => '출처별 업데이트 결과';

  @override
  String get eventRefreshSourceResultsHint => '이번에 시도한 출처입니다. 읽은 수는 분석된 일정이며, 미확인 항목이 이미 저장되었을 수도 있습니다.';

  @override
  String get eventRefreshSourceReadFailed => '읽기 실패';

  @override
  String get eventRefreshSourceWriteUnconfirmed => '처리 미완료';

  @override
  String get eventRefreshSourceEmpty => '가져올 일정 없음';

  @override
  String get eventRefreshSourceSucceeded => '읽기 완료';

  @override
  String eventRefreshSourceFetched(String value) {
    return '읽음: $value';
  }

  @override
  String eventRefreshSourceInserted(String value) {
    return '추가: $value';
  }

  @override
  String eventRefreshSourceDuplicates(String value) {
    return '중복: $value';
  }

  @override
  String eventRefreshSourceRejected(String value) {
    return '건너뜀: $value';
  }

  @override
  String eventRefreshSourceFailedCount(String value) {
    return '실패 또는 미확인: $value';
  }

  @override
  String get recommendationReviewBody => '본문 확인 완료';

  @override
  String get recommendationReviewCover => '표지 확인 완료';

  @override
  String get recommendationReviewSubEvents => '하위 행사 글과 이미지 확인 완료';

  @override
  String get recommendationExternalCoverLinkOnly => '외부 표지 이미지는 표시하지 않습니다. 링크가 있다면 원본 사이트에서 확인하세요.';

  @override
  String get copyrightContact => '저작권 신고 및 이의 제기 문의';

  @override
  String get darkNotebookMode => '다이어리 다크 모드';

  @override
  String get recommendationNoMatches => '현재 필터와 일치하는 추천이 없어요.';

  @override
  String get recommendationFavorite => '즐겨찾기';

  @override
  String get recommendationOpenSource => '원본 사이트 열기';

  @override
  String get ledgerCurrentFilters => '현재 필터';

  @override
  String get ledgerSourceSchedule => '일정';

  @override
  String get ledgerAllAccountEntries => '계정의 모든 내역';

  @override
  String get ledgerAccountFilteredEntries => '계정 내역 · 현재 필터';

  @override
  String get ledgerAllDates => '모든 날짜';

  @override
  String get ledgerFilterDates => '날짜로 필터링';

  @override
  String get ledgerClearDates => '날짜 지우기';

  @override
  String get ledgerApplyDates => '적용';

  @override
  String get ledgerLoadMore => '더 불러오기';

  @override
  String get ledgerNextPageFailed => '다음 페이지를 불러오지 못했어요';

  @override
  String get ledgerClearFilters => '필터 모두 지우기';

  @override
  String get ledgerNoRecords => '아직 기록이 없어요';

  @override
  String get ledgerNoFilterMatches => '현재 필터에 맞는 기록이 없어요';

  @override
  String get ledgerEntryCurrency => '이 기록의 통화';

  @override
  String get ledgerAccountMainCurrency => '계정 기본 통화';

  @override
  String get ledgerMainCurrencyUnavailable => '확인할 수 없음';

  @override
  String get ledgerNewMainCurrency => '새 기본 통화';

  @override
  String get ledgerCurrencyCodeSearch => '통화 코드 검색';

  @override
  String get ledgerCurrencyNoMatches => '일치하는 통화가 없어요';

  @override
  String get ledgerRecordBackToToday => '오늘로 돌아가기';

  @override
  String get ledgerDiscardUnsentProposal => '보내지 않은 제안 삭제';

  @override
  String get ledgerAmountInvalid => '0보다 큰 금액을 입력하세요.';

  @override
  String get ledgerPointsInvalid => '0보다 큰 정수 포인트를 입력하세요.';

  @override
  String get ledgerPointsProposalLimit => '이 방향의 제안 포인트 한도를 초과했습니다.';

  @override
  String get ledgerDeleteEntireAccount => '계정 전체를 삭제할까요?';

  @override
  String get ledgerKeepAccount => '계정 유지';

  @override
  String get ledgerAccountDeviceOnly => '이 기기에서만 사용 · 공유 안 함';

  @override
  String get ledgerDeleteAccountImpact => '계정이 비활성화되어 목록에서 사라집니다. 기존 내역은 삭제되지 않습니다.';
}
