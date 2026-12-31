// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get adminNewAccountStorageDefault => '新個人帳號預設儲存位置';

  @override
  String get adminNewAccountStorageGuide => '儲存後只影響之後新增的個人帳號，不影響既有帳號、已選擇的儲存位置或廠商帳號。';

  @override
  String get newAccountStorageGuide => '在「使用者選單 → 資料儲存位置」操作：雲端轉本機，選「此裝置」並確認；本機轉雲端，選「雲端」並確認。搬移需連網，並符合目的地的方案與額度。本機資料不會自動同步。';

  @override
  String get offlineModeLabel => '離線';

  @override
  String get offlineImageUnavailable => '此照片目前無法離線查看。';

  @override
  String get offlineCopyAddress => '複製地址';

  @override
  String get offlineCopyLink => '複製連結';

  @override
  String get offlineReferenceCopied => '已複製到剪貼簿';

  @override
  String get eventReferenceCopied => '已複製';

  @override
  String get offlineUseDevice => '離線使用此裝置';

  @override
  String get offlineSetPin => '設定／重設離線 PIN';

  @override
  String get offlineSetupHint => '請設定 8–12 位數字 PIN。離線權限最長 7 天，且不會超過付費方案到期日。';

  @override
  String get offlinePin => '離線 PIN';

  @override
  String get offlineConfirmPin => '確認離線 PIN';

  @override
  String get offlineUnlockFailed => 'PIN 不符、暫時鎖定，或離線權限已到期。';

  @override
  String get offlinePinSaved => '離線 PIN 已儲存在這台裝置。一般登出或切換儲存位置不會清除 PIN；只有使用「此裝置」且離線資格仍有效時才能解鎖。';

  @override
  String get offlineNoEligibleAccounts => '這台裝置目前沒有可離線解鎖的帳號。';

  @override
  String get offlinePinSetupDirections => '請先在同一個 App 或瀏覽器連網登入。到「使用者選單 → 儲存位置」，選擇「此裝置」，再點「設定／重設離線 PIN」。忘記 PIN 也可在這裡重設。';

  @override
  String get offlineLockSwitch => '鎖定並切換帳號';

  @override
  String get offlineOnlineSwitch => '回登入畫面（保留離線資格）';

  @override
  String get offlineWorkspaceHint => '正在離線使用。變更只存於此裝置。';

  @override
  String get offlineReconnectHint => '若已恢復網路，請使用帳號密碼重新登入。';

  @override
  String get offlineSetupFailed => '無法儲存離線 PIN。請確認帳號、網路及本機方案。';

  @override
  String get offlineInvalidValue => '請輸入有效的內容。';

  @override
  String get subscriptionLocalFreeName => '本機免費版';

  @override
  String get subscriptionLocalFreeFeature => '可免費新增或修改本機資料，資料不會自動同步到其他裝置。';

  @override
  String get registrationStorageExplanation => '新個人帳號的預設儲存位置由管理員設定。登入後，可到「設定 → 資料儲存位置」查看或切換。';

  @override
  String get homeUnfinishedPastSchedules => '前三天未完成的行程';

  @override
  String get stockRunSelectedDate => '補跑指定日';

  @override
  String get stockRunSelectedDateHint => '只處理所選日期，不會刪除其他日期的資料。';

  @override
  String get noMoreData => '沒有更多資料了';

  @override
  String get ledgerDeclineShare => '取消查看';

  @override
  String get ledgerDeclineShareExplanation => '取消後將無法再查看此共享帳戶，但不會刪除原帳戶資料。';

  @override
  String get ledgerDeclineShareConfirm => '確定要取消查看此共享帳戶嗎？';

  @override
  String get ledgerStopSharing => '停止分享';

  @override
  String get ledgerStopSharingConfirm => '確定要停止分享此帳戶嗎？';

  @override
  String get ledgerAllowProposalsConfirm => '確定要允許對方提交變更提案嗎？';

  @override
  String get ledgerStopProposalsConfirm => '確定要停止接受變更提案嗎？尚未審核的提案將被拒絕。';

  @override
  String get ledgerAllowImageChanges => '允許變更圖片';

  @override
  String get ledgerStopImageChanges => '停止圖片異動權限';

  @override
  String get ledgerAllowImageChangesConfirm => '確定要允許對方直接變更帳戶圖片嗎？圖片變更不需審核。';

  @override
  String get ledgerStopImageChangesConfirm => '確定要停止對方的圖片異動權限嗎？';

  @override
  String get sharedLedgerStatisticsUnavailable => '共享帳戶統計尚未啟用，請聯絡管理者。';

  @override
  String get sharedLedgerStatisticsLoadFailed => '無法載入共享帳戶統計。';

  @override
  String get adminReactivateAccount => '恢復帳號';

  @override
  String get adminAccountReactivated => '帳號已恢復，使用者可重新登入。';

  @override
  String get adminAccountReactivationPurgeStarted => '正式刪除已開始，無法恢復帳號。';

  @override
  String get previewAccountImage => '預覽帳戶圖片';

  @override
  String get accountImageMissing => '尚未設定封面。';

  @override
  String get accountImageReadFailed => '無法讀取這張封面。';

  @override
  String get accountImageChangeFailed => '無法更換封面，仍保留原圖。';

  @override
  String get ledgerSharedAccount => '共享帳戶';

  @override
  String get accountPurgeMoreFiles => '已清理一批檔案，帳號仍停用。請再次執行刪除以繼續。';

  @override
  String get accountPurgeInProgress => '這筆刪除正在處理中，請稍後重試。';

  @override
  String get adminDisableAccount => '停用帳號';

  @override
  String get adminDisabledAccounts => '已停用帳號';

  @override
  String get accountDisabled => '此帳號不可使用';

  @override
  String get ledgerSubmitProposal => '送出變更提案';

  @override
  String get ledgerProposalSent => '提案已送出，等待分享者審核。';

  @override
  String get ledgerStopProposals => '停止接受變更提案';

  @override
  String get ledgerApproveProposal => '核可提案';

  @override
  String get ledgerRejectProposal => '拒絕提案';

  @override
  String get ledgerShareAccount => '分享帳戶';

  @override
  String get ledgerSharedWithMe => '收到的共享帳戶';

  @override
  String get ledgerAllowProposals => '允許提交變更提案';

  @override
  String get ledgerPendingProposals => '待審核提案';

  @override
  String get adminSpecialAuthorization => '新增特殊授權';

  @override
  String get adminSpecialAuthorizationFee => '費用（新台幣，0 表示免費）';

  @override
  String get viewFeedbackScreenshots => '查看截圖';

  @override
  String get noFeedbackScreenshots => '沒有截圖';

  @override
  String get refreshList => '重新整理清單';

  @override
  String get cloudDeleteUnconfirmedLocalCopyKept => '雲端清理結果尚未確認，已保留本機副本。請勿重複轉移，請先重新整理並聯絡管理者確認。';

  @override
  String get cloudZeroHistoryTransferWarning => '雲端方案不保留逐題答題紀錄。轉移時會略過這些紀錄，確認轉移完成後會清除本機副本；遊戲總分與進度仍會轉移。';

  @override
  String cloudHistoryOmitted(int count) {
    return '已轉至雲端；依方案設定，略過 $count 筆逐題答題紀錄。';
  }

  @override
  String get billingCycle => '付款週期';

  @override
  String get billingMonthly => '月繳';

  @override
  String get billingQuarterly => '季繳';

  @override
  String billingMonthlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '每月 NT\$$priceString';
  }

  @override
  String get billingPeriodPrice => '每期價格（TWD）';

  @override
  String get cloudAnswerRetention => '雲端答題紀錄保留天數（0＝不保留）';

  @override
  String get answerHistoryNotRetained => '不保留雲端答題紀錄';

  @override
  String get coreQuotaExplanation => '核心資料為行事曆、記帳明細、積分明細及回憶，各自計算上限。';

  @override
  String get coreQuotaWithoutPoints => '行事曆、記帳明細及回憶，各自計算上限。';

  @override
  String get localImagesDeviceOnly => '本機圖片使用裝置空間；不含雲端圖片容量。';

  @override
  String get cloudSubmissionExplanation => '即使選擇本機儲存，推薦活動與景點仍是雲端投稿。可投稿的筆數依你的雲端方案而定，只計算尚未到期的投稿。';

  @override
  String get cloudPlanSubmissionQuotaExplanation => '推薦活動與景點各有投稿上限，只計算尚未到期的投稿。';

  @override
  String get localFreeCloudSubmissionExplanation => '沒有其他有效的雲端權益時，依適用的雲端免費版額度計算。';

  @override
  String get activeEventSubmissions => '尚未到期的活動投稿';

  @override
  String get activePlaceSubmissions => '尚未到期的景點投稿';

  @override
  String get subscriptionConfigurationMissing => '尚未設定適用額度，僅可讀取，無法新增、修改或刪除。請聯絡管理者。';

  @override
  String get recordInputInvalid => '請填寫描述及大於 0 的數值。';

  @override
  String get recordTextInvalid => '格式錯誤，請填寫描述、加減符號及非零數值（最多 4 位小數），例如：午餐-120；薪資+30000。尚未儲存，請修正後重送。';

  @override
  String get pointRecordTextInvalid => '格式錯誤，積分須為非零整數，例如：運動+10；遲到-2。尚未儲存，請檢查每筆內容後重送。';

  @override
  String get localSubscriptionRequiredForChanges => '本機方案未啟用，僅可查看或刪除資料。請先訂閱並由管理者開通。';

  @override
  String get quotaNotLimited => '不限制';

  @override
  String get subscriptionLocalPaidExpiryFallback => '付費方案到期後，若有適用的本機免費版，仍可依免費版新增或修改本機資料。';

  @override
  String get subscriptionCurrentLocalInactive => '目前儲存位置：此裝置（未訂閱本機方案）';

  @override
  String get subscriptionCurrentLocalPromotion => '目前儲存位置：此裝置（活動期間開放）';

  @override
  String get dataStorageLocalPromotionNoSubscription => '活動期間可暫時使用；尚未訂閱本機方案，活動結束後僅可查詢或刪除。';

  @override
  String get accountNoLongerAvailable => '此帳號已被刪除或登入已失效，請重新登入。';

  @override
  String get accessDenied => '沒有使用權限';

  @override
  String get activityName => '活動名稱';

  @override
  String get add => '新增';

  @override
  String get ageMax => '最大年齡';

  @override
  String get ageMin => '最低年齡';

  @override
  String get ai => 'AI助理';

  @override
  String get alarmUpdateFailed => '提醒設定失敗，請稍後再試';

  @override
  String get alarmSettingsSavedDeviceNotUpdated => '提醒設定已儲存，但未能更新此裝置的通知。';

  @override
  String get alarmDialogTitle => '行程提醒設定';

  @override
  String get alarmNoReminder => '不提醒';

  @override
  String get alarmRetryDeviceUpdate => '重試裝置通知';

  @override
  String get allCities => '全部城市';

  @override
  String get alreadyStarted => '已經開始';

  @override
  String get amountLabel => '值';

  @override
  String get answerExample => '答案範例';

  @override
  String get answerHere => '在這裡輸入答案';

  @override
  String get answerOptions => '答案選項';

  @override
  String get answerOptionsHint => '請使用逗號分隔選項';

  @override
  String get appTitle => '生活導航';

  @override
  String get askAdministrator => '請管理員協助';

  @override
  String get askAdministratorDescription => '開啟郵件程式寄出申請；管理員處理後會回覆你的信箱。';

  @override
  String get back => '返回';

  @override
  String get blocklyEditor => 'Blockly 編輯器';

  @override
  String get scratchToolbox => '積木工具箱';

  @override
  String get scratchDraft => '指令草稿';

  @override
  String get scratchTryRun => '試跑';

  @override
  String get scratchBackToBoard => '回棋盤';

  @override
  String get scratchClearDraft => '清空草稿';

  @override
  String get scratchClearConfirmation => '要清空已排好的指令嗎？棋盤和分數不會改變。';

  @override
  String get scratchPreparing => '正在準備指令…';

  @override
  String get scratchRunning => '執行中…';

  @override
  String get scratchRunFailed => '無法執行指令，草稿仍保留。';

  @override
  String get cancel => '取消';

  @override
  String get cancelAlarm => '取消鬧鐘';

  @override
  String get captureScreen => '擷取畫面';

  @override
  String get categoryLabel => '分類';

  @override
  String get check => '檢查';

  @override
  String get checkPath => '檢查路徑';

  @override
  String get choosePhoto => '選擇照片';

  @override
  String get clear => '清除';

  @override
  String get clickHereToSeeMore => '點我看更多';

  @override
  String get close => '關閉';

  @override
  String get maximizeWindow => '視窗最大化';

  @override
  String get restoreWindow => '還原視窗';

  @override
  String get resizeWindow => '拖曳以調整視窗大小';

  @override
  String get expandSection => '展開';

  @override
  String get collapseSection => '收合';

  @override
  String get addAccountingDetail => '新增記帳明細';

  @override
  String get addPointDetail => '新增積分明細';

  @override
  String get completeAndReview => '完成並回顧';

  @override
  String get confirm => '確定';

  @override
  String get confirmDelete => '確定刪除?';

  @override
  String congratulationsScore(num score) {
    return '恭喜！得分：$score';
  }

  @override
  String get continueLabel => '繼續';

  @override
  String continueLevel(int level) {
    return '繼續第 $level 關';
  }

  @override
  String get correctAnswer => '正確答案';

  @override
  String get gameAnswerCorrect => '答對了！';

  @override
  String get gameAnswerIncorrect => '再看看這題';

  @override
  String gameAnswerSelected(String answer) {
    return '你的答案：$answer';
  }

  @override
  String get coverPhotoOptional => '封面照片（選填）';

  @override
  String get create => '建立';

  @override
  String get dataCleanupAction => '查看並選擇是否清理超額／全部資料';

  @override
  String get dataCleanupByDate => '依日期清理個人資料';

  @override
  String get dataCleanupChooseModules => '選擇要清理的模組';

  @override
  String get dataCleanupRemindersFailed => '此裝置上有部分提醒未能取消。';

  @override
  String get ledgerCurrencySaveFailed => '無法變更帳戶主幣別。';

  @override
  String get ledgerCurrencyRefreshFailed => '主幣別已儲存，但帳戶摘要未能更新。';

  @override
  String get ledgerIdentityRefreshFailed => '帳戶已儲存，但清單未能更新。請重試讀取。';

  @override
  String get ledgerAccountCurrencyHistory => '變更主幣別不會換算舊明細的金額，也不會改寫原幣別。';

  @override
  String get dataCleanupRefreshFailed => '資料已清理，但相關畫面未能更新。';

  @override
  String get ledgerAccountCreated => '已新增帳戶';

  @override
  String get dataCleanupGameHistory => '遊戲紀錄';

  @override
  String get dataCleanupGameProgressWarning => '刪除遊戲紀錄可能影響過關進度。';

  @override
  String get dataCleanupDateNothing => '沒有符合這個日期的資料。';

  @override
  String get dataCleanupBeforeDate => '截止日期（不含當天）';

  @override
  String get dataCleanupPreviewFailed => '無法讀取預覽。尚未刪除任何資料。';

  @override
  String get dataCleanupRecordsRemoved => '預計減少筆數';

  @override
  String get dataCleanupMonthlyRollups => '建立或更新的月合計';

  @override
  String get dataCleanupMonthlyRollupHint => '清理帳務時，只保留各帳戶及幣別的每月淨額。';

  @override
  String get dataCleanupCutoffExcluded => '只處理早於這一天的資料。';

  @override
  String get dataCleanupIrreversible => '刪除後無法復原。';

  @override
  String dataCleanupDateDone(int reclaimed, int monthly) {
    return '已減少 $reclaimed 筆資料，保留或更新 $monthly 筆月合計。';
  }

  @override
  String get dataCleanupDateChanged => '資料已變更。請重新預覽後再確認。';

  @override
  String get dataCleanupDateUnavailable => '雲端日期清理尚未啟用。';

  @override
  String get dataCleanupAll => '全部清除';

  @override
  String get dataCleanupAllConfirm => '確定清除所選儲存位置的全部個人資料嗎？刪除後無法復原。';

  @override
  String get dataCleanupConfirmTitle => '確認刪除';

  @override
  String get dataCleanupExcess => '只清超額';

  @override
  String get dataCleanupExcessConfirm => '確定只刪除超過目前額度的資料嗎？刪除後無法復原。';

  @override
  String get dataCleanupFailed => '資料清理失敗';

  @override
  String get dataCleanupNoOverage => '目前沒有超過額度的雲端資料。';

  @override
  String get dataCleanupSuccess => '資料清理完成';

  @override
  String get dataCleanupTargetEmail => '使用者 Email（留空為自己）';

  @override
  String get dataCleanupTitle => '清理資料';

  @override
  String get dataClearLocalAction => '清除本機資料';

  @override
  String get dataClearLocalConfirm => '這會永久清除這台裝置上的所有個人資料，且無法復原。清除後可再嘗試切換至雲端。確定繼續嗎？';

  @override
  String get dataClearLocalFailed => '無法清除本機資料，請稍後再試';

  @override
  String get dataClearLocalSuccess => '本機資料已清除';

  @override
  String get dataClearLocalTitle => '清除本機資料';

  @override
  String get dataMoveToLocal => '將雲端資料移到此裝置';

  @override
  String get dataMoveToLocalConfirm => '系統會先複製並驗證資料，再從雲端刪除。完成後資料只有這台裝置、這個瀏覽器及目前的瀏覽器使用者設定檔看得到；換裝置、換瀏覽器或清除網站資料時不會自動出現，且可能永久遺失。確定繼續嗎？';

  @override
  String get dataMoveToLocalFailed => '部分資料無法搬移，雲端原始資料已保留。';

  @override
  String get dataMoveToLocalSuccess => '雲端資料已移到此裝置。';

  @override
  String get dateClear => '清除日期';

  @override
  String get days => '天';

  @override
  String get delete => '刪除';

  @override
  String get deleteError => '刪除失敗';

  @override
  String get ledgerRecordDeleted => '已刪除明細。';

  @override
  String deleteNumberedItem(int number, String name) {
    return '要刪除第 $number 項「$name」嗎？';
  }

  @override
  String get deleteOk => '✅ 刪除完成';

  @override
  String get description => '描述';

  @override
  String get discardChanges => '捨棄變更';

  @override
  String get dislike => '不喜歡';

  @override
  String get downloaded => '✅ 已下載';

  @override
  String get edit => '編輯';

  @override
  String get email => '電子郵件';

  @override
  String get emailAlreadyInUse => '帳號已經被人註冊。';

  @override
  String get emailNotConfirmed => '帳號尚未驗證';

  @override
  String get emailRateLimitExceeded => '驗證信寄送次數過多，請稍後再試。';

  @override
  String get endDate => '結束日期';

  @override
  String get endsToday => '已經開始，今日結束';

  @override
  String get endTime => '結束時間';

  @override
  String get englishRpgAdventureTitle => '英文 RPG 冒險';

  @override
  String get enterAnswer => '請輸入答案';

  @override
  String get excelColumnHeaderActivityName => '活動名稱_______________________';

  @override
  String get excelColumnHeaderAgeMax => '最大年齡';

  @override
  String get excelColumnHeaderAgeMin => '最低年齡';

  @override
  String get excelColumnHeaderDescription => '描述______';

  @override
  String get excelColumnHeaderEndDate => '結束日期__';

  @override
  String get excelColumnHeaderEndTime => '結束時間';

  @override
  String get excelColumnHeaderFee => '費用';

  @override
  String get excelColumnHeaderId => '活動 id_______________________';

  @override
  String get excelColumnHeaderIsFree => '免費 ?';

  @override
  String get excelColumnHeaderIsOutdoor => '戶外 ?';

  @override
  String get excelColumnHeaderKeywords => '關鍵字_______________________';

  @override
  String get excelColumnHeaderMasterUrl => '活動網址_______________________';

  @override
  String get excelColumnHeaderPriceMax => '最高價格';

  @override
  String get excelColumnHeaderPriceMin => '最低價格';

  @override
  String get excelColumnHeaderSponsor => '相關單位';

  @override
  String get excelColumnHeaderStartDate => '開始日期__';

  @override
  String get excelColumnHeaderStartTime => '開始時間';

  @override
  String get externalLinkOpenFailed => '無法開啟連結，請稍後再試';

  @override
  String get fee => '費用';

  @override
  String get free => '免費';

  @override
  String get go => '前往';

  @override
  String get calendarChooseMonth => '選擇年月';

  @override
  String get calendarPreviousYear => '上一年';

  @override
  String get calendarNextYear => '下一年';

  @override
  String get calendarBrowsingMonth => '目前瀏覽';

  @override
  String get calendarThisMonth => '本月';

  @override
  String get calendarBackToThisMonth => '回到本月';

  @override
  String get hint => '提示';

  @override
  String get indoor => '室內';

  @override
  String get invalidEmail => '帳號格式錯誤';

  @override
  String get isFree => '免費 ?';

  @override
  String get isOutdoor => '室外 ?';

  @override
  String get keywords => '關鍵字';

  @override
  String get like => '喜歡';

  @override
  String get loading => '載入中…';

  @override
  String get loadingSections => '正在載入章節…';

  @override
  String get manualEntry => '手動新增';

  @override
  String get masterUrl => '連結';

  @override
  String get eventPlaceLink => '地點與連結';

  @override
  String get eventPlaceLinkAdd => '新增地點或連結';

  @override
  String get eventPlaceLinkSet => '已填連結';

  @override
  String get eventPlaceLinkClearAddress => '清除地址';

  @override
  String get eventPlaceLinkClearLink => '清除連結';

  @override
  String get eventPlaceLinkUnrecognized => '無法識別連結格式，原文仍會保留。';

  @override
  String get month => '月';

  @override
  String get moreActions => '更多';

  @override
  String get networkError => '無法連線，請檢查網路後再試。';

  @override
  String get verifyingAccount => '正在驗證帳號…';

  @override
  String get adminPricingDeleteCheckFailed => '無法確認是否可刪除，請重試。';

  @override
  String get accountVerificationFailed => '暫時無法驗證帳號，請重試。';

  @override
  String get subscriptionLoadFailed => '方案資料載入失敗，請重試。';

  @override
  String get next => '下一題';

  @override
  String nextFreeHour(String startTime, String endTime) {
    return '今天 $startTime～$endTime 沒有行程';
  }

  @override
  String get nextMonth => '下一個月';

  @override
  String get noData => '沒有資料';

  @override
  String get noEmailError => '請輸入帳號';

  @override
  String get noInfoAvailable => '沒有資料';

  @override
  String get noPipes => '沒有可用管線';

  @override
  String get notFilled => '尚未填寫';

  @override
  String get notSupportUpload => '⚠️ 此平台尚未支援上傳';

  @override
  String ongoingUntil(String date) {
    return '進行中，至 $date';
  }

  @override
  String get openChatGPT => '開啟 ChatGPT';

  @override
  String get outdoor => '戶外';

  @override
  String get parsing => '解析';

  @override
  String get pay => '付費';

  @override
  String get postText => '貼上活動全文...';

  @override
  String get previous => '上一題';

  @override
  String get previousMonth => '上一個月';

  @override
  String priceEarningsRatio(String value) {
    return '本益比：$value';
  }

  @override
  String get priceMax => '最高價格';

  @override
  String get priceMin => '最低價格';

  @override
  String get publishedContentDeleteAdminOnly => '已公開資料僅限管理員刪除。您仍可編輯，儲存後會轉為待審核。';

  @override
  String get previouslyPublishedContentDeleteAdminOnly => '此資料曾經公開，僅限管理員刪除。您仍可繼續編輯並重新送審。';

  @override
  String get submissionPermissionDenied => '目前帳號尚未取得投稿寫入權限，請聯絡管理員更新投稿權限設定。';

  @override
  String get publishedSubmission => '已公開';

  @override
  String get publishedSubmissionTooltip => '已經公開此資訊，所有人均可閱覽。';

  @override
  String get registrationSuccessful => '註冊成功。';

  @override
  String relativeStrengthIndex(String value) {
    return '相對強弱指標：$value';
  }

  @override
  String get repeatOptions => '重複次數';

  @override
  String get repeatOptionsEvery => '每';

  @override
  String get repeatOptionsEveryDay => '每天';

  @override
  String get repeatOptionsEveryMonth => '每月';

  @override
  String get repeatOptionsEveryTwoMonths => '每兩個月';

  @override
  String get repeatOptionsEveryTwoWeeks => '每兩週';

  @override
  String get repeatOptionsEveryWeek => '每週';

  @override
  String get repeatOptionsEveryYear => '每年';

  @override
  String get repeatOptionsOnce => '僅一次';

  @override
  String get calendarRepeatSettings => '重複行程';

  @override
  String get calendarRepeatNone => '不重複';

  @override
  String get replacePhoto => '更換';

  @override
  String get requiredField => '此欄位不可空白';

  @override
  String get restart => '重新開始';

  @override
  String get replayGameLevel => '重玩本關';

  @override
  String get retry => '重試';

  @override
  String get review => '審核';

  @override
  String get save => '儲存';

  @override
  String get scrambledWords => '要重新排列的單字';

  @override
  String get scrollThisArea => '在此區域上下滑動';

  @override
  String get search => '搜尋';

  @override
  String get searchKeywords => '關鍵字搜尋(逗點分隔)';

  @override
  String get recommendationEasySearchHint => '搜尋名稱或關鍵字';

  @override
  String get recommendationAnyDate => '不限日期';

  @override
  String get recommendationClearDiscovery => '清除全部';

  @override
  String get recommendationSearchAndFilters => '搜尋與篩選';

  @override
  String get recommendationViewResults => '查看結果';

  @override
  String get recommendationCollapseFilters => '收起篩選';

  @override
  String get adjustSearchFilters => '調整篩選';

  @override
  String activeSearchFilterCount(int count) {
    return '已套用 $count 個條件';
  }

  @override
  String get recommendationMoreFilters => '更多篩選';

  @override
  String get recommendationCitySearch => '搜尋城市或縣市';

  @override
  String get applyEventCities => '套用：全部城市';

  @override
  String applySelectedEventCities(int count) {
    return '套用 $count 個城市';
  }

  @override
  String get eventCitiesSelectionHint => '可勾選多個城市，按套用才更新清單。';

  @override
  String get recommendationNoMatchingCities => '目前載入的城市沒有符合項目。';

  @override
  String get recommendationUnmarkedFilterHint => '未標示費用、場地或年齡的項目仍會顯示，不代表符合篩選。出發前請查看原站。';

  @override
  String get recommendationChooseAge => '適合年齡';

  @override
  String get recommendationAnyAge => '不限年齡';

  @override
  String recommendationAgeRange(int min, int max) {
    return '$min–$max 歲';
  }

  @override
  String get recommendationAgeUnmarked => '適合年齡未標示';

  @override
  String get recommendationPriceUnmarked => '費用未標示';

  @override
  String get recommendationVenueUnmarked => '室內／戶外未標示';

  @override
  String get recommendationLoadedNoMatches => '目前載入的推薦沒有符合的結果。可查看更多，或調整篩選。';

  @override
  String get recommendationCustomDates => '自選日期';

  @override
  String get secondaryCategoryLabel => '次分類';

  @override
  String get setAlarm => '設定鬧鐘';

  @override
  String get setAlarmCompleted => '✅ 設定鬧鐘完成';

  @override
  String get speak => '語音輸入';

  @override
  String get speakingText => '播放語音';

  @override
  String get pressToPlayAudio => '按下後播放語音';

  @override
  String get gameInstructions => '遊戲說明';

  @override
  String get gameInstructionsGeneral => '依畫面提示完成題目。喇叭可播放語音；麥克風點一下開始說話，再點一下完成；可拖曳的方塊請拖到目標位置，答題後再按檢查或送出。';

  @override
  String get gameInstructionsGrammar => '選出正確的文法答案，完成句子。';

  @override
  String get gameInstructionsSentence => '把詞塊排成正確的順序。';

  @override
  String get gameInstructionsSpeaking => '說出畫面提示的句子。';

  @override
  String get gameInstructionsTranslation => '選出符合題意的翻譯。';

  @override
  String get gameInstructionsSocial => '選出最適合這個情境的回應。';

  @override
  String get gameInstructionsWordSearch => '依序找出答案的字母。';

  @override
  String get gameInstructionsPuzzleMap => '把地圖拼回完整的圖案。';

  @override
  String get gameInstructionsMonomino => '用箭頭引導角色抵達終點。';

  @override
  String get gameInstructionsPolyomino => '把積木拼成一條連通的路。';

  @override
  String get gameInstructionsScratch => '避開障礙，找到寶藏。';

  @override
  String get gameInstructionsScratchMaze => '穿過迷宮，帶角色找到寶藏。';

  @override
  String get gameInstructionsMarioTranslation => '收集能完成翻譯的正確詞語。';

  @override
  String get gameHelpGoal => '本關目標';

  @override
  String get gameHelpControls => '操作方式';

  @override
  String get gameHelpTips => '小提示';

  @override
  String get gameHelpChoose => '點選答案';

  @override
  String get gameHelpArrange => '拖曳詞塊調整順序';

  @override
  String get gameHelpLetters => '按順序點選字母';

  @override
  String get gameHelpDifficulty => '選擇難度';

  @override
  String get gameHelpDrag => '拖曳物件到對應位置';

  @override
  String get gameHelpRotate => '點一下積木即可旋轉';

  @override
  String get gameHelpBlocks => '在編輯器串接指令積木';

  @override
  String get gameHelpRead => '點喇叭或可朗讀的文字來聽內容。';

  @override
  String get gameHelpReadOnDevice => '使用可用的朗讀按鈕在此裝置播放。';

  @override
  String get gameHelpNoDeviceVoice => '此裝置目前沒有適用語音，不會切換成線上朗讀。';

  @override
  String get gameHelpResetBoard => '使用遊戲畫面的重玩按鈕重置棋盤。';

  @override
  String get gameHelpRerunBlocks => '再按一次試跑，就會從頭執行指令。';

  @override
  String get gameHelpMazeStep => '每個方向積木只移動一格；串接多個積木或用重複積木，就能走得更遠。';

  @override
  String get gameHelpReplayAfterRound => '在結算畫面選擇重玩本關。';

  @override
  String get checkOption => '勾選';

  @override
  String get startSpeaking => '點一下開始說話';

  @override
  String get finishSpeaking => '點一下完成';

  @override
  String get answerBeforeCheck => '答題後再檢查';

  @override
  String get selectAnswer => '勾選答案';

  @override
  String get dragItem => '拖曳';

  @override
  String get submitAnswer => '送出';

  @override
  String get difficulty => '難易度';

  @override
  String get moveLeft => '向左移動';

  @override
  String get moveRight => '向右移動';

  @override
  String get jump => '跳躍';

  @override
  String get shoot => '發射';

  @override
  String get speakingTitle => '口說練習';

  @override
  String get speakUp => '說出來';

  @override
  String get sponsor => '相關單位';

  @override
  String get startDate => '開始日期';

  @override
  String startsInDays(int count) {
    return '$count 天後開始';
  }

  @override
  String get startsToday => '今天開始';

  @override
  String get startsTomorrow => '明天開始';

  @override
  String get startTime => '開始時間';

  @override
  String get statusNotStarted => '尚未開始';

  @override
  String get subUrl => '連結';

  @override
  String get switchToList => '切換為清單';

  @override
  String get toBeDetermined => '待定';

  @override
  String get today => '今日';

  @override
  String get todayLifeOverview => '今日生活總覽';

  @override
  String get toggleView => '切換檢視模式';

  @override
  String get tooManyRequests => '操作過於頻繁，請稍後再試。';

  @override
  String get totalAmount => '總金額';

  @override
  String get twoOptionsRequired => '請至少輸入兩個答案選項';

  @override
  String get unableToLoadDocument => '無法載入這份文件。';

  @override
  String get unknownError => '未知的錯誤';

  @override
  String get unpublishedSubmission => '尚未公開';

  @override
  String get unsavedChangesPrompt => '變更尚未儲存，確定要捨棄嗎？';

  @override
  String get eventDraftLeaveTitle => '變更尚未儲存';

  @override
  String get eventDraftLeaveHint => '放棄只會丟棄這次草稿，不會更動原紀錄。';

  @override
  String get eventDraftKeepEditing => '繼續編輯';

  @override
  String get eventDraftDiscard => '放棄變更';

  @override
  String get uploadExcel => '上傳 Csv';

  @override
  String get uploadFailed => '❌ 上傳失敗';

  @override
  String get uploadInProgress => '❌ 前次上傳尚在執行中';

  @override
  String get uploadSuccess => '✅ 上傳成功';

  @override
  String get url => '網址';

  @override
  String get weekDayFri => '五';

  @override
  String get weekDayMon => '一';

  @override
  String get weekDaySat => '六';

  @override
  String get weekDaySun => '日';

  @override
  String get weekDayThu => '四';

  @override
  String get weekDayTue => '二';

  @override
  String get weekDayWed => '三';

  @override
  String get wordSearchTitle => '單字搜尋';

  @override
  String get year => '年';

  @override
  String get accountSecurity => '帳號安全';

  @override
  String get adminPasswordHelpBody => '您好，我無法登入 Life Pilot，請協助處理密碼修改。\n\n管理員處理後，請回覆此信箱通知結果。';

  @override
  String adminPasswordHelpEmailUnavailable(String email) {
    return '無法開啟郵件程式，請寄信至 $email。';
  }

  @override
  String get adminPasswordHelpOpened => '已開啟郵件程式，請確認內容後寄出。';

  @override
  String get adminPasswordHelpSubject => 'Life Pilot 密碼修改申請';

  @override
  String get adminPasswordResetDescription => '輸入求助者的帳號信箱，由系統產生臨時密碼。請回覆使用者，提醒登入後立即改成自己的密碼。';

  @override
  String get adminPasswordResetFailed => '無法建立臨時密碼，請稍後再試。';

  @override
  String get adminPasswordResetSend => '產生臨時密碼';

  @override
  String get adminPasswordResetTitle => '協助使用者重設密碼';

  @override
  String get adminPasswordResetUserEmail => '使用者信箱';

  @override
  String get adminPasswordResetUserNotFound => '找不到這個使用者帳號。';

  @override
  String get adminAccountCreateAccountType => '帳號類型';

  @override
  String get adminAccountCreateAction => '核准並建立帳號';

  @override
  String get adminAccountCreateAlreadyExists => '此信箱已有帳號，請改用重設密碼功能。';

  @override
  String get adminAccountCreateFailed => '無法建立帳號，請稍後再試。';

  @override
  String adminAccountCreateSuccessful(String email) {
    return '已建立 $email，請將臨時密碼安全回覆給使用者。';
  }

  @override
  String get personalAccountTitle => '一般使用者帳號';

  @override
  String get registrationAdminApprovalTitle => '申請建立帳號';

  @override
  String get registrationAdminApprovalDescription => '註冊不需填寫密碼。請填入帳號送出；核准並建立帳號後，管理員會回覆臨時密碼。';

  @override
  String get registrationAdminApprovalAction => '寄給管理員';

  @override
  String get registrationAdminApprovalSubject => 'Life Pilot 帳號建立申請';

  @override
  String registrationAdminApprovalBody(String accountType) {
    return '帳號類型：$accountType\n\n我已閱讀並同意目前的隱私權政策與服務條款。請管理員審核並協助建立帳號，再回覆此信箱通知結果。';
  }

  @override
  String get registrationAdminApprovalOpened => '已開啟郵件草稿，請確認後寄出。帳號尚未建立，請等待管理員核准。';

  @override
  String get adminTemporaryPasswordCopied => '已複製臨時密碼。';

  @override
  String get adminTemporaryPasswordCopy => '複製臨時密碼';

  @override
  String adminTemporaryPasswordCreated(String email) {
    return '已為 $email 建立臨時密碼。';
  }

  @override
  String get adminTemporaryPasswordInstruction => '請複製後回覆給使用者，並提醒使用者登入後立即到「帳號安全」修改密碼。';

  @override
  String get adminTemporaryPasswordLabel => '臨時密碼';

  @override
  String get changePassword => '修改密碼';

  @override
  String get changePasswordFailed => '無法更新密碼，請確認目前密碼後再試一次。';

  @override
  String get changePasswordSuccessful => '密碼已更新。';

  @override
  String get confirmPassword => '確認密碼';

  @override
  String get currentPassword => '目前密碼';

  @override
  String get currentPasswordIncorrect => '目前密碼不正確。';

  @override
  String get hidePassword => '隱藏密碼';

  @override
  String get login => '  登入  ';

  @override
  String get loginAnonymously => '訪客登入';

  @override
  String get loginError => '登入失敗，請再試一次。';

  @override
  String get loginRelated => 'loginRelated';

  @override
  String get logout => '登出';

  @override
  String get logoutConfirmation => '確定要登出目前帳號嗎？';

  @override
  String get logoutError => '登出失敗，請再試一次。';

  @override
  String get moduleAuthorization => '模組授權';

  @override
  String get moduleAuthorizationDescription => '設定一般使用者可額外使用的功能。首頁與功能選單會同步套用。';

  @override
  String get moduleAuthorizationLoadFailed => '無法讀取模組授權，請確認帳號或稍後再試。';

  @override
  String get moduleAuthorizationNoAccess => '目前未開放額外功能。';

  @override
  String get moduleAuthorizationNotDeployed => '模組授權尚未部署，請先在 Supabase 執行授權 SQL。';

  @override
  String get moduleAuthorizationSaved => '模組授權已更新。';

  @override
  String get moduleAuthorizationSaveFailed => '授權未正確更新，請重新查詢後再試。';

  @override
  String get moduleAuthorizationSearchFirst => '請先輸入並查詢使用者 Email。';

  @override
  String get moduleAuthorizationUserNotFound => '找不到這個使用者帳號，請確認 Email。';

  @override
  String get newPassword => '新密碼';

  @override
  String get noPasswordError => '請輸入密碼';

  @override
  String get noRecoverySession => '系統找不到有效的「驗證憑證」或該憑證已經過期';

  @override
  String get password => '密碼';

  @override
  String get passwordDoesNotMeetPolicy => '新密碼不符合安全規則，請增加英文字母、數字或符號後再試。';

  @override
  String get passwordHelpDescription => '忘記密碼請寄信給管理員；處理後，管理員會回覆此信箱。';

  @override
  String get passwordHelpTitle => '管理員協助';

  @override
  String get passwordMismatch => '兩次輸入的密碼不一致。';

  @override
  String get passwordMustBeDifferent => '新密碼不可與目前密碼相同。';

  @override
  String get passwordReauthenticationRequired => '基於安全考量，請先使用信箱驗證重設密碼。';

  @override
  String get passwordRecoveryChoiceDescription => '請選擇透過驗證信自行重設，或寄信請管理員協助。';

  @override
  String get passwordRecoveryChoiceTitle => '選擇重設方式';

  @override
  String get passwordUpdateSuccessful => '密碼已更新，請使用新密碼登入。';

  @override
  String get register => '  註冊  ';

  @override
  String get registerError => '註冊失敗，請再試一次。';

  @override
  String get registrationVerificationRequired => '註冊成功，請前往信箱完成驗證後再登入。';

  @override
  String get resetByEmailVerification => '用驗證信重設';

  @override
  String get resetByEmailVerificationDescription => '系統會寄送安全連結，由你自行設定新密碼。';

  @override
  String get resetPassword => '重設密碼';

  @override
  String resetPasswordCooldown(int seconds) {
    return '$seconds 秒後可重寄';
  }

  @override
  String get resetPasswordEmail => '重設密碼信已寄出，請檢查信箱。';

  @override
  String get resetPasswordEmailNotFound => '帳號未註冊';

  @override
  String get resetPasswordError => '重設密碼失敗，請再試一次。';

  @override
  String get showPassword => '顯示密碼';

  @override
  String get updatePassword => '更新密碼';

  @override
  String get weakPassword => '密碼長度必須至少為 8 個字元';

  @override
  String get wrongUserPassword => '帳號密碼錯誤';

  @override
  String get dashboardLoadFailed => '資料載入失敗，請稍後再試';

  @override
  String get dashboardUpdatingCard => '正在更新…';

  @override
  String get dashboardShowingPrevious => '更新失敗，顯示上次資料。';

  @override
  String get dashboardSettingSaveFailed => '設定儲存失敗，請稍後再試';

  @override
  String get dashboardAccountInUse => '使用中';

  @override
  String get dashboardAccountClearSelection => '清除常用帳戶';

  @override
  String get dashboardAccountClearHint => '只清除首頁的選擇，不會刪除帳戶或明細。';

  @override
  String get dashboardAccountOneEntry => '僅用於這一筆';

  @override
  String get home => '首頁';

  @override
  String get homeInsightDiscover => '今天還沒有行程，從感興趣的活動或景點開始安排吧';

  @override
  String get homeInsightReadyForReview => '今日行程已串連回憶、收支與積分，完成後可一次整理';

  @override
  String homeInsightResolveConflicts(int count) {
    return '今明兩天有 $count 個行程時間重疊，建議先調整安排。';
  }

  @override
  String homeInsightReviewOverdue(int count) {
    return '今天有 $count 個已結束行程尚未確認，別讓重要事情被遺漏。';
  }

  @override
  String get homeJourneyReviewHint => '完成行程時，可一併整理下列項目。';

  @override
  String get language => '語言';

  @override
  String get languageChinese => '中文';

  @override
  String get languageEnglish => '英文';

  @override
  String get languageJapanese => '日文';

  @override
  String get languageKorean => '韓文';

  @override
  String get pageRelated => 'pageRelated';

  @override
  String get pageSelectorTooltip => '功能選單';

  @override
  String get settings => '設定';

  @override
  String get userMenuButton => '使用者選單';

  @override
  String get accountDeletionCloudOnly => '只有雲端模式可申請刪除帳號，請先將儲存位置切換為雲端。';

  @override
  String get adminPricingAccountingQuota => '記帳明細';

  @override
  String get adminPricingAnswerDays => '答題紀錄保留天數';

  @override
  String get adminPricingCalendarQuota => '行事曆筆數';

  @override
  String get adminPricingCreate => '建立新版本';

  @override
  String get adminPricingCreated => '新收費版本已建立；舊版本與既有使用者權益保持不變';

  @override
  String adminPricingCreateFailed(String error) {
    return '無法儲存收費版本：$error';
  }

  @override
  String adminPricingDeleteConfirmation(String name) {
    return '確定刪除 $name？只有未被任何訂閱或權益使用的版本才能刪除。';
  }

  @override
  String get adminPricingDeleted => '收費版本已刪除。';

  @override
  String get adminPricingDeleteInUse => '此版本已被使用，無法修改或刪除。請建立新版本。';

  @override
  String get adminPricingPriceRule => '免費版價格為 0；付費版價格須大於 0。';

  @override
  String get adminPricingDeleteTitle => '刪除收費版本';

  @override
  String get adminPricingEffectiveDate => '生效日期';

  @override
  String get adminPricingGameQuota => '自建遊戲題目';

  @override
  String get adminPricingImageQuota => '圖片容量（MB）';

  @override
  String get adminPricingLocalZeroUnlimited => '本機核心資料與題目填 0 代表不限量。雲端投稿額度另計。';

  @override
  String get adminPricingMemoryQuota => '回憶紀錄';

  @override
  String get adminPricingPointQuota => '積分明細';

  @override
  String get adminPricingQuarterlyPrice => '每季價格（TWD）';

  @override
  String get adminPricingRequired => '請填寫版本名稱與所有數字';

  @override
  String get adminPricingShareQuota => '行事曆分享人數';

  @override
  String get adminPricingSubtitle => '新版本只影響之後付款或加購的權益';

  @override
  String get adminPricingTitle => '建立使用者收費版本';

  @override
  String get adminPricingUpdate => '更新版本';

  @override
  String get adminPricingUpdated => '使用者收費版本已更新；既有訂閱權益快照不受影響';

  @override
  String get adminPricingVersionHint => '例如 2026-Q4';

  @override
  String get adminPricingVersionName => '版本名稱';

  @override
  String get adminSubscriptionAddQuota => '增加額度，不覆蓋尚未到期的權益';

  @override
  String get adminSubscriptionAddQuotaHint => '開啟後會將這筆新版額度與舊版額度相加';

  @override
  String get adminSubscriptionCloud => '雲端版';

  @override
  String get adminSubscriptionDeleteAll => '刪除全部訂閱與額度設定';

  @override
  String adminSubscriptionDeleteConfirmation(String email) {
    return '確定刪除 $email 的訂閱與額度設定嗎？使用者資料不會被刪除。';
  }

  @override
  String get adminSubscriptionDeleted => '訂閱與額度設定已刪除。';

  @override
  String adminSubscriptionDeleteEntitlementConfirmation(String version) {
    return '確定只刪除這一筆 $version 額度嗎？其他額度與使用者資料會保留。';
  }

  @override
  String get adminSubscriptionDeleteTitle => '刪除訂閱設定';

  @override
  String get adminSubscriptionEmail => '使用者 Email';

  @override
  String get adminSubscriptionEmailOrAllHint => '輸入 Email 查單一使用者；留白後按搜尋可列出全部。';

  @override
  String get adminSubscriptionAllUsers => '所有使用者目前訂閱與累加額度';

  @override
  String adminSubscriptionActiveCount(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '有效額度 $countString 筆';
  }

  @override
  String get adminSubscriptionEntitlementDeleted => '這一筆額度已刪除，其他額度仍保留。';

  @override
  String get adminSubscriptionEntitlements => '已建立的額度';

  @override
  String get adminSubscriptionExpiry => '本次權益到期日';

  @override
  String get adminSubscriptionExpiryMustBeFuture => '到期日必須晚於現在；同日到期請改選明日或之後。';

  @override
  String get adminSubscriptionSimilarQuotaTitle => '已有有效額度';

  @override
  String get adminSubscriptionSimilarQuotaMessage => '這位使用者目前已有有效額度，是否仍要增加一筆？';

  @override
  String get adminSubscriptionAddQuotaConfirm => '仍要增加';

  @override
  String get adminSubscriptionExtend => '延長';

  @override
  String get adminSubscriptionExtend90Days => '延長 90 天';

  @override
  String get adminSubscriptionExtended => '訂閱期限已延長 90 天。';

  @override
  String adminSubscriptionExtendedDays(int days) {
    return '訂閱期限已延長 $days 天。';
  }

  @override
  String get adminSubscriptionExtensionDays => '延長天數';

  @override
  String get adminSubscriptionFree => '免費版';

  @override
  String get adminSubscriptionInactiveWarning => '連續 3 個月未新增或修改資料，帳號及雲端資料會自動清除。';

  @override
  String get adminSubscriptionInvalidExtensionDays => '請輸入 1 至 3650 的天數。';

  @override
  String get adminSubscriptionLoadedForEditing => '已載入目前訂閱，可修改後儲存。';

  @override
  String get adminSubscriptionLocal => '本機不限量';

  @override
  String get adminSubscriptionLookupRequired => '請先查詢資料';

  @override
  String get adminSubscriptionMultiplier => '購買額度倍率';

  @override
  String get adminSubscriptionNoExpiry => '免費版沒有到期日';

  @override
  String get adminSubscriptionNoPricing => '請先建立收費版本';

  @override
  String get adminSubscriptionNote => '補充說明';

  @override
  String get adminSubscriptionNotFound => '查無訂閱資料';

  @override
  String get adminSubscriptionNotFoundCreate => '可為此使用者建立新訂閱。';

  @override
  String get adminSubscriptionPaid => '付費版';

  @override
  String get adminSubscriptionPlan => '方案';

  @override
  String get adminSubscriptionPricingVersion => '收費版本';

  @override
  String get adminSubscriptionSave => '儲存訂閱設定';

  @override
  String get adminSubscriptionSaved => '使用者訂閱設定已儲存';

  @override
  String adminSubscriptionSaveFailed(String error) {
    return '儲存失敗：$error';
  }

  @override
  String get adminSubscriptionStoragePlan => '儲存方案';

  @override
  String get adminSubscriptionSubtitle => '套用付款當下的收費版本與額度';

  @override
  String adminSubscriptionTimes(int count) {
    return '$count 倍';
  }

  @override
  String get adminSubscriptionTitle => '管理使用者訂閱';

  @override
  String get adminSubscriptionUserNotFound => '找不到這個使用者帳號';

  @override
  String get adminVendorPricingCreated => '廠商收費版本已建立。';

  @override
  String get adminVendorPricingSubtitle => '未來付款使用最新生效版本；已購買權益保留當時快照。';

  @override
  String get adminVendorPricingTitle => '建立廠商收費版本';

  @override
  String get adminVendorPricingUpdated => '廠商收費版本已更新。';

  @override
  String get adminVendorSubscriptionSaved => '廠商訂閱已儲存。';

  @override
  String get adminVendorSubscriptionSubtitle => '指定廠商帳號的收費版本、額度倍數與到期日。';

  @override
  String get adminVendorSubscriptionTitle => '管理廠商訂閱';

  @override
  String get calendarInvitationQuotaExceeded => '已達行事曆分享上限，請先停止分享或升級方案。';

  @override
  String get dataCleanupCloudExplanation => '請先確認目前雲端超額項目，再選擇只清超額或清除全部個人資料。';

  @override
  String get dataStorageCloud => '雲端';

  @override
  String get dataStorageCloudWarning => '雲端資料可跨裝置使用，並受到目前方案額度限制。';

  @override
  String get dataStorageLocal => '此裝置';

  @override
  String get localAccessRequired => '此帳號尚未開通本機儲存權限。';

  @override
  String get calendarHolidaysUnavailable => '部分假日資料未取得。';

  @override
  String get calendarLoadingEvents => '正在讀取本月行程…';

  @override
  String calendarDayReading(String date) {
    return '正在讀取 $date 的行程…';
  }

  @override
  String calendarDayReadFailed(String date) {
    return '無法讀取 $date 的行程。';
  }

  @override
  String get calendarRefreshingEvents => '正在更新本月行程…';

  @override
  String get calendarShowingPreviousEvents => '更新失敗，顯示上次讀到的行程。';

  @override
  String get dataStorageLocalWarning => '本機資料只有這台裝置、這個瀏覽器及目前的瀏覽器使用者設定檔看得到。換裝置、換瀏覽器或換瀏覽器設定檔時不會自動出現；解除安裝 App、清除網站或瀏覽器資料可能永久遺失。資料在方案額度內時可移回雲端。';

  @override
  String get storageSettingsCurrentLocation => '目前儲存位置';

  @override
  String get storageSettingsTransfer => '移轉資料';

  @override
  String get storageSettingsReconnectToTransfer => '資料移轉需要連線。請在網路恢復後重新登入。';

  @override
  String get storageSettingsTransferDescription => '移轉會變更資料的儲存位置，執行前會請你確認。';

  @override
  String get storageSettingsExportDescription => '匯出是一份副本，不會移轉或刪除原始資料。';

  @override
  String get storageExportScope => '匯出範圍';

  @override
  String get dataExportCalendar => '行事曆';

  @override
  String get dataExportAccounting => '記帳帳戶與明細';

  @override
  String get dataExportPoints => '積分帳戶與明細';

  @override
  String get storageExportEmpty => '此範圍沒有可匯出的資料。';

  @override
  String get storageExportWorking => '正在匯出…';

  @override
  String get storageSettingsDeviceExportOnly => '此頁只提供此裝置的資料匯出。';

  @override
  String get storageSettingsCleanupDescription => '清理會移除資料。確認前請先檢查清理範圍。';

  @override
  String get dataStorageTitle => '儲存位置';

  @override
  String dataUploadQuotaExceeded(String resource, int used, int incoming, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat incomingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String incomingString = incomingNumberFormat.format(incoming);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return '已取消上傳：$resource 雲端目前已有 $usedString 筆，本次要上傳 $incomingString 筆，但方案額度為 $quotaString 筆。';
  }

  @override
  String get dataUploadToCloud => '將本機資料上傳雲端（管理員）';

  @override
  String get dataUploadToCloudAction => '將本機資料移到雲端';

  @override
  String get dataUploadToCloudConfirm => '系統會先檢查全部本機資料是否符合目前方案額度。只有整批上傳並驗證成功後，才會刪除這台裝置的本機資料並切換為雲端模式；若超額或失敗則維持本機模式。確定繼續嗎？';

  @override
  String get dataUploadToCloudFailed => '部分本機資料無法上傳，已保留在這台裝置。';

  @override
  String get dataUploadToCloudSuccess => '本機資料已上傳雲端。';

  @override
  String get quotaFreePeriodActive => '目前生效中';

  @override
  String get quotaFreePeriodAutomaticHint => '只有設定的開始至結束時間內不限制新增容量。';

  @override
  String get quotaFreePeriodClear => '清除設定';

  @override
  String get quotaFreePeriodClearConfirm => '確定移除不限額度期間？移除後會立即恢復原方案額度。';

  @override
  String get quotaFreePeriodCleared => '不限額度活動已移除。';

  @override
  String get quotaFreePeriodDescription => '此期間新增的雲端資料不受方案額度限制；期間結束後自動恢復原方案額度。';

  @override
  String get quotaFreePeriodDisabled => '未啟用';

  @override
  String get quotaFreePeriodEdit => '修改期間';

  @override
  String get quotaFreePeriodEmpty => '尚未設定不限額度期間。';

  @override
  String get quotaFreePeriodEnabled => '啟用此期間';

  @override
  String get quotaFreePeriodEnd => '結束時間';

  @override
  String get quotaFreePeriodEnded => '已結束';

  @override
  String get quotaFreePeriodInvalidRange => '結束時間必須晚於開始時間。';

  @override
  String get quotaFreePeriodName => '活動名稱';

  @override
  String get quotaFreePeriodNew => '建立期間';

  @override
  String get quotaFreePeriodSaved => '不限額度活動已儲存。';

  @override
  String get quotaFreePeriodSaveFailed => '無法儲存不限額度活動。';

  @override
  String get quotaFreePeriodScheduled => '尚未開始';

  @override
  String get quotaFreePeriodStart => '開始時間';

  @override
  String get quotaFreePeriodTitle => '不限額度活動';

  @override
  String get quotaFreePeriodTargetAccounts => '適用帳號';

  @override
  String get quotaFreePeriodTargetAccountsHint => '可輸入多個 Email，以逗號或換行分隔；留白表示適用所有一般使用者。';

  @override
  String get quotaFreePeriodAllUsers => '適用所有一般使用者';

  @override
  String quotaFreePeriodSelectedUsers(int count) {
    return '僅適用 $count 個指定帳號';
  }

  @override
  String get quotaFreePeriodUserBanner => '活動期間新增資料不限量，且可自由切換雲端與此裝置；活動結束後恢復原方案額度。';

  @override
  String get quotaFreePeriodUserBannerShort => '活動期間新增資料不限量。';

  @override
  String get quotaFreePeriodDetailsHint => '查看詳細內容';

  @override
  String quotaFreePeriodEndsOn(String date) {
    return '活動將於 $date 結束。';
  }

  @override
  String get quotaFreePeriodEndingToday => '活動將於今天結束。';

  @override
  String quotaFreePeriodEndingInDays(int days) {
    return '活動將於 $days 天後結束。';
  }

  @override
  String get quotaFreePeriodReminderDays => '結束前提醒天數（選填）';

  @override
  String get quotaFreePeriodReminderDaysHint => '留空時只顯示一般活動說明直到結束當天。';

  @override
  String get quotaFreePeriodReminderDaysInvalid => '提醒天數請輸入 1～365，或留空。';

  @override
  String quotaFreePeriodReminderSummary(int days) {
    return '結束前 $days 天提醒使用者';
  }

  @override
  String get quotaFreePeriodUnnamed => '未命名活動';

  @override
  String get recordCategoryAllowance => '補助';

  @override
  String get subscriptionActualQuotaTitle => '目前版本與實際額度';

  @override
  String subscriptionCloudVersionName(String version) {
    return '雲端 $version';
  }

  @override
  String get subscriptionCommonFeatures => '兩種方案皆可使用';

  @override
  String get subscriptionCommonFeaturesDetail => '行事曆、記帳、積分、推薦活動與景點，以及管理者遊戲題庫。本機資料不限量；股票與商業企劃書僅限管理者。';

  @override
  String get subscriptionCurrentAdmin => '目前權限：管理員（不限額度）';

  @override
  String get subscriptionCurrentCloudPlus => '目前方案：雲端 Plus';

  @override
  String get subscriptionCurrentFree => '目前方案：雲端免費版';

  @override
  String get subscriptionCurrentLocalPlus => '目前方案：本機 Plus';

  @override
  String get subscriptionDeleteRecordHint => '刪除後會同步重新計算今日小計與總計。';

  @override
  String subscriptionDowngradeWarning(String date) {
    return '雲端資料已超過免費額度，請在 $date 前移轉或清除超額資料。';
  }

  @override
  String subscriptionExpiringSoon(int days) {
    return '訂閱將於 $days 天內到期';
  }

  @override
  String subscriptionPartialExpiringSoon(int days) {
    return '部分訂閱將於 $days 天內到期';
  }

  @override
  String get subscriptionPartialExpiryImpact => '其他訂閱仍有效；到期後的剩餘累積額度如下。';

  @override
  String get subscriptionExpiringCloudImpact => '到期後依剩餘有效雲端額度使用；無有效付費額度時改用免費額度。超額資料依寬限期清理。';

  @override
  String get subscriptionExpiringLocalImpact => '未續訂時，若仍適用本機免費版，可以繼續新增或修改；否則只能查詢或刪除本機資料。';

  @override
  String get subscriptionLocalNoCalendarSharing => '行事曆分享只在雲端儲存模式提供。';

  @override
  String get subscriptionQuotaScheduleTitle => '額度到期變化';

  @override
  String subscriptionQuotaAfterExpiry(String date) {
    return '$date 到期後的可用額度';
  }

  @override
  String get subscriptionEffectiveDate => '生效日期';

  @override
  String get subscriptionFreeName => '雲端免費版';

  @override
  String get subscriptionFreePrice => '免費';

  @override
  String get subscriptionImagePlusOnly => '圖片上傳功能僅提供給 Plus 使用者。';

  @override
  String get subscriptionImageStorage => '圖片容量';

  @override
  String get subscriptionInactiveAccountWarning => '免費帳戶沒有到期日；若連續 3 個月沒有新增或修改資料，帳戶及雲端資料將由系統自動清除。';

  @override
  String get subscriptionLatestLocalVersionTitle => '下次付款適用的本機 Plus 版本';

  @override
  String get subscriptionLocalAnswerHistory => '本機答題紀錄不限制筆數';

  @override
  String get subscriptionLocalPaidFeature => '有效訂閱期間，此裝置上的紀錄與圖片不限制數量；資料不會自動出現在其他裝置';

  @override
  String get subscriptionCloudSubmissionUsage => '雲端投稿用量';

  @override
  String get subscriptionLocalPaidName => '本機 Plus';

  @override
  String subscriptionLocalUsage(int used) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);

    return '此裝置已使用 $usedString 筆／不限制';
  }

  @override
  String subscriptionLocalVersionName(String version) {
    return '本機 $version';
  }

  @override
  String subscriptionNextCloudVersionName(String version) {
    return '下次付款適用：雲端 $version';
  }

  @override
  String get subscriptionNextCloudVersionTitle => '下次付款適用的雲端版本';

  @override
  String subscriptionNextLocalVersionName(String version) {
    return '下次付款適用：本機 $version';
  }

  @override
  String get subscriptionNextVersionTitle => '下次付款適用的最新版本';

  @override
  String subscriptionOverageItem(String resource, int used, int quota, int excess) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat excessNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String excessString = excessNumberFormat.format(excess);

    return '$resource：已用 $usedString／額度 $quotaString，超出 $excessString';
  }

  @override
  String get subscriptionPlansTitle => '方案與訂閱';

  @override
  String get subscriptionPlusName => '雲端 Plus';

  @override
  String get subscriptionPlusPersonalRecords => '行事曆、記帳、積分、回憶各 300 筆雲端資料';

  @override
  String get subscriptionPlusPrice => '每季 NT\$129 起';

  @override
  String get subscriptionPricingVersion => '目前版本';

  @override
  String get subscriptionPurchaseComingSoon => 'App 內訂閱即將開放';

  @override
  String get subscriptionPurchaseExplanation => '目前尚不能購買 Plus。商店付款功能上線後，此頁會顯示正式價格、續訂條款，以及購買、恢復購買與管理訂閱功能。';

  @override
  String get subscriptionQuarterlyPayment => '每季費用';

  @override
  String get subscriptionQuotaMultiplier => '額度倍率';

  @override
  String get subscriptionQuotaReached => '目前方案的資料額度已滿，請先刪除舊資料後再新增，或升級 Plus。';

  @override
  String subscriptionQuotaReachedDetail(int used, int quota, int remaining) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat remainingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String remainingString = remainingNumberFormat.format(remaining);

    return '雲端額度已滿：目前已使用 $usedString／$quotaString 筆，還可新增 $remainingString 筆。請先刪除舊資料、改存此裝置，或升級 Plus。';
  }

  @override
  String get subscriptionRenewalRequired => '寫入遭拒，請重新整理額度；若仍無法使用，請聯絡管理者。';

  @override
  String subscriptionUsage(int used, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return '已使用 $usedString／$quotaString';
  }

  @override
  String subscriptionValidUntil(String date) {
    return '有效期限至 $date';
  }

  @override
  String subscriptionVersionOffer(String version, String date, int price) {
    return '$version・$date 生效・每季 NT\$$price';
  }

  @override
  String get vendorContentQuotaReached => '有效刊登額度已滿，請移除尚未結束的資料，或升級廠商方案。';

  @override
  String get vendorImageQuotaReached => '廠商圖片額度已滿，請移除圖片或升級廠商方案。';

  @override
  String vendorPlanActivityQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '尚未到期的活動投稿最多 $countString 筆';
  }

  @override
  String vendorPlanAttractionQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '尚未到期的景點投稿最多 $countString 筆';
  }

  @override
  String vendorPlanImageQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '圖片容量 $countString MB';
  }

  @override
  String get vendorPricingActiveOnlyNote => '額度只計算尚未結束的內容；已過期內容不占有效刊登額度。';

  @override
  String get vendorPricingDescription => '可先免費使用，再依組織需求增加公開資料數與成效統計期間。';

  @override
  String get vendorPricingTitle => '合作廠商方案';

  @override
  String get vendorQuotaFullHint => '已有額度用完，請先升級方案或移除有效資料再新增。';

  @override
  String get vendorQuotaNearFullHint => '額度即將用完，建議投稿前先查看可用方案。';

  @override
  String vendorQuotaRemaining(int count, String suffix) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '尚可使用 $countString$suffix';
  }

  @override
  String get weatherClouds => '多雲';

  @override
  String get addToSchedule => '加入行程';

  @override
  String get addToCalendarHint => '加入至行事曆';

  @override
  String get addToMemoryHint => '加入至回憶';

  @override
  String get copyContent => '複製內容';

  @override
  String get copyContentHint => '複製後會建立一筆獨立資料，原資料不會改變。';

  @override
  String get copyToPage => '複製到';

  @override
  String get copyCalendarDestinationHint => '在行事曆建立一筆新行程。';

  @override
  String get copyMemoryDestinationHint => '在回憶走廊儲存一筆新回憶。';

  @override
  String get copyRefreshPending => '畫面未能更新。';

  @override
  String get addSchedule => '新增行程';

  @override
  String get calendarCancelAllShares => '取消全部分享';

  @override
  String get calendarCancelSingleShare => '取消分享這個事件';

  @override
  String get calendarInvitationAccept => '接受';

  @override
  String get calendarInvitationAccepted => '已接受';

  @override
  String get calendarInvitationAccountNotFound => '找不到這個帳號。';

  @override
  String get calendarInvitationDecline => '拒絕';

  @override
  String get calendarInvitationDeclined => '已拒絕';

  @override
  String get calendarInvitationDuplicate => '這些事件已經分享給此帳號。';

  @override
  String get calendarInvitationEventUnavailable => '選取的事件已不存在或無法分享，請重新整理後再選擇。';

  @override
  String get calendarInvitationFailed => '無法更新行事曆邀請。';

  @override
  String calendarInvitationFailedWithReason(String reason) {
    return '無法更新行事曆邀請：$reason';
  }

  @override
  String get calendarInvitationPending => '等待接受';

  @override
  String get calendarInvitationRevoked => '已停止分享';

  @override
  String get calendarInvitationSelfInvite => '不能邀請自己的帳號。';

  @override
  String get calendarInvitationSent => '邀請已送出。';

  @override
  String get calendarInvitationStateChanged => '邀請狀態已變更，請重新整理後再操作。';

  @override
  String get calendarWholeShare => '整本行事曆（可編輯、刪除）';

  @override
  String get calendarWholeShareDescription => '受邀者接受後，可查看及編輯或刪除你現有和日後新增的行程。刪除會影響原行程。你可以撤銷授權。';

  @override
  String get calendarSelectedReadOnly => '分享指定行程，對方只能查看。';

  @override
  String get calendarInvite => '邀請查看者';

  @override
  String get calendarSendShare => '送出分享';

  @override
  String get calendarInviteHint => '輸入帳號 Email，多個帳號請用逗號或換行分隔';

  @override
  String get calendarDayEmpty => '這一天沒有行程。';

  @override
  String get calendarNoShareableEvents => '目前沒有可分享的事件。';

  @override
  String get calendarNoSharedEvents => '目前沒有已分享的事件。';

  @override
  String get calendarReceivedInvitations => '接收區塊';

  @override
  String get calendarSearchEmail => 'Email';

  @override
  String get calendarSearchEvent => '事件';

  @override
  String get calendarSelectEventRequired => '請至少選擇一個要分享的事件。';

  @override
  String get calendarSentInvitations => '邀請區塊';

  @override
  String get calendarShareAllEvents => '分享全部事件';

  @override
  String calendarSharedBy(String account) {
    return '由 $account 分享';
  }

  @override
  String get calendarSharedReadOnly => '共用行事曆・只能查看';

  @override
  String get calendarShareEvents => '選擇要分享的事件';

  @override
  String get calendarSharing => '共用行事曆';

  @override
  String get calendarSharingUpdated => '共用行事曆已更新。';

  @override
  String get calendarStopReceiving => '停止查看';

  @override
  String get pagCalendar => 'pagCalendar';

  @override
  String get reminderOptions => '提醒時間';

  @override
  String get reminderOptions15MinutesBefore => '15分鐘前';

  @override
  String get reminderOptions30MinutesBefore => '30分鐘前';

  @override
  String get reminderOptionsDefaultDayBefore8am => '前1天早上8點';

  @override
  String get reminderOptionsDefaultSameDay8am => '當天早上8點';

  @override
  String get reminderOptionsOneHourBefore => '1小時前';

  @override
  String get reminderOptionsOneMonthBefore => '1個月前';

  @override
  String get reminderOptionsOneWeekBefore => '1週前';

  @override
  String get reminderOptionsTwoDaysBefore => '2天前';

  @override
  String get reminderOptionsTwoWeeksBefore => '2週前';

  @override
  String get scheduleAlreadyStarted => '行程已開始';

  @override
  String get scheduleAwaitingReview => '待確認行程';

  @override
  String scheduleConflictBeforeSave(int count, String details) {
    return '此時段與 $count 個未完成行程重疊：\n$details\n仍要儲存嗎？';
  }

  @override
  String get calendarConflictTitle => '行程時段重疊';

  @override
  String get calendarConflictDraft => '本次行程';

  @override
  String get calendarConflictExisting => '既有行程';

  @override
  String get calendarConflictOverlap => '重疊時段';

  @override
  String get calendarConflictBackToEdit => '返回修改';

  @override
  String get calendarConflictSaveAnyway => '仍要儲存';

  @override
  String get calendarConflictReadFailed => '無法檢查行程衝突，尚未儲存。';

  @override
  String scheduleConflictCount(int count) {
    return '今明日有 $count 組行程時間重疊';
  }

  @override
  String scheduleConflictToday(int count) {
    return '今天有 $count 組行程時間重疊';
  }

  @override
  String scheduleConflictTomorrow(int count) {
    return '明天有 $count 組行程時間重疊';
  }

  @override
  String get scheduleDuplicateConfirmation => '此項目已在行事曆中，仍要再次加入嗎？';

  @override
  String get scheduleNeedsReview => '行程已結束，記得確認是否完成';

  @override
  String scheduleNeedsReviewCount(int count) {
    return '有 $count 個行程待確認';
  }

  @override
  String scheduleStartsInHours(int count) {
    return '$count 小時後開始';
  }

  @override
  String scheduleStartsInMinutes(int count) {
    return '$count 分鐘後開始';
  }

  @override
  String get todaySchedule => '今日行程';

  @override
  String tomorrowScheduleCount(int count) {
    return '明天有 $count 個行程';
  }

  @override
  String get upcomingSchedule => '近日行程';

  @override
  String viewRemainingSchedules(int count) {
    return '查看另外 $count 個行程';
  }

  @override
  String get attractionAddEdit => '新增／編輯景點';

  @override
  String get completeEventMessage => '完成後此行程會從今日列表消失';

  @override
  String get completeEventTitle => '完成行程';

  @override
  String get eventCompletionOnly => '只完成行程';

  @override
  String get eventCompletionOptional => '附加紀錄（選填）';

  @override
  String get eventCompletionReview => '這次會新增';

  @override
  String get eventCompletionNoAccount => '尚未選擇帳戶，仍可完成行程。';

  @override
  String get eventCompletionEnterAmount => '請輸入大於零的數值';

  @override
  String get eventCompletionRetryReminder => '重試提醒';

  @override
  String get eventAdd => '新增活動';

  @override
  String get eventAddEdit => '新增／編輯活動';

  @override
  String get eventAddOk => '✅ 已新增活動';

  @override
  String get eventAddSub => '新增細項';

  @override
  String get calendarSubEvents => '子行程';

  @override
  String get calendarAddSubEvent => '新增子行程';

  @override
  String get calendarUntitledSubEvent => '未命名子行程';

  @override
  String get calendarRemoveSubEvent => '移除子行程';

  @override
  String get eventAlreadyExists => '此活動已存在';

  @override
  String get eventCompleted => '行程已完成';

  @override
  String get eventCompletionNotConfirmed => '無法確認行程是否已完成。請先到行事曆確認，再決定是否重試。';

  @override
  String get eventCompletionAccountsChanged => '常用帳戶已變更或正在切換。請確認目前所選帳戶，再補登尚未新增的明細。';

  @override
  String get eventCompletionRolledBack => '行程與所選明細均未儲存。';

  @override
  String eventCompletionUnconfirmed(String items) {
    return '未確認：$items';
  }

  @override
  String get eventCompletionCheckBeforeAdding => '請先確認是否已有對應紀錄，再決定是否補登。';

  @override
  String get eventCompletionMemoryKept => '回憶已存在，未覆蓋原有內容。';

  @override
  String get eventCompletionAlreadyDone => '此行程已完成，未新增附帶紀錄。';

  @override
  String get eventCompletionNotFound => '找不到此行程，未新增附帶紀錄。';

  @override
  String get calendarCompletionReminderNotUpdated => '行程已儲存，但未能更新此裝置的提醒。';

  @override
  String eventCompletedWithRecords(String items) {
    return '行程已完成：$items';
  }

  @override
  String get eventDelete => '刪除活動';

  @override
  String get eventExpense => '支出';

  @override
  String get eventIncome => '收入';

  @override
  String get eventRefresh => '更新推薦活動';

  @override
  String get eventRefreshFailed => '推薦活動更新失敗，請稍後再試。';

  @override
  String eventRefreshFailedSummary(int successful, int attempted, int failed) {
    return '更新未完成：共 $attempted 個來源，成功 $successful 個、失敗 $failed 個，請稍後再試。';
  }

  @override
  String get eventRefreshRunning => '推薦活動正在更新，請稍後再查看。';

  @override
  String get eventRefreshSucceeded => '推薦活動已更新。';

  @override
  String eventRefreshSucceededSummary(int successful, int attempted, int failed) {
    return '更新完成：共 $attempted 個來源，成功 $successful 個、失敗 $failed 個。';
  }

  @override
  String get eventSaved => '✅ 活動已儲存';

  @override
  String get eventSaveError => '活動名稱不可為空';

  @override
  String get eventSaveFailed => '活動儲存失敗，請稍後再試';

  @override
  String eventSessionCount(int count) {
    return '共 $count 個場次';
  }

  @override
  String get editorSaved => '已儲存。';

  @override
  String get editorSavedOutsideFilter => '已儲存，不在目前篩選結果。';

  @override
  String get editorSavedRefreshFailed => '清單未能更新。';

  @override
  String get calendarEditorAdvanced => '進階設定';

  @override
  String get eventSub => '細項活動';

  @override
  String get findRecommendedEvent => '找推薦活動';

  @override
  String get findRecommendedPlace => '找推薦景點';

  @override
  String multiDayEvent(int count) {
    return '連續 $count 天';
  }

  @override
  String get noEventsToUpload => '❌ 沒有可上傳的活動';

  @override
  String get pageRecommendEvent => 'pageRecommendEvent';

  @override
  String get personalEvent => '行事曆';

  @override
  String get recommendEvent => '推薦活動';

  @override
  String get recommendEventZero => '目前沒有推薦活動';

  @override
  String get recommendPlaces => '推薦景點';

  @override
  String get recommendPlacesZero => '目前沒有推薦景點';

  @override
  String get vendorActiveActivities => '有效活動';

  @override
  String get vendorActiveAttractions => '有效景點';

  @override
  String vendorActivityAttractionMix(int activities, int attractions) {
    return '有效活動 $activities 筆・有效景點 $attractions 筆';
  }

  @override
  String get vendorActivityLabel => '活動';

  @override
  String get vendorAllActivities => '全部投稿';

  @override
  String get vendorAllShort => '全部';

  @override
  String get vendorAnalyticsCardClicks => '導航點擊';

  @override
  String get vendorAnalyticsDays => '成效天數（0＝不提供）';

  @override
  String vendorAnalyticsDescription(int days) {
    return '最近 $days 天，使用者與您的活動及景點互動成效。';
  }

  @override
  String get vendorAnalyticsDislikes => '不喜歡';

  @override
  String get vendorAnalyticsEmpty => '內容公開並產生瀏覽互動後，這裡會顯示成效資料。';

  @override
  String get vendorAnalyticsLikes => '喜歡';

  @override
  String get vendorAnalyticsPageViews => '頁面瀏覽';

  @override
  String get vendorAnalyticsRegistrationClicks => '報名點擊';

  @override
  String get vendorAnalyticsSaves => '收藏';

  @override
  String get vendorAnalyticsTitle => '成效統計';

  @override
  String get vendorAttractionLabel => '景點';

  @override
  String get vendorAttractionSubmissionGuideTitle => '讓更多人發現您的景點';

  @override
  String get vendorClickThroughRate => '瀏覽轉點擊';

  @override
  String get vendorContentMixTitle => '內容概況';

  @override
  String get vendorCreateAccountAction => '建立主辦單位帳號';

  @override
  String get vendorRecruitmentHeadline => '讓你的活動走進參加者的行事曆';

  @override
  String get vendorRecruitmentBenefit => '讓參加者收藏、排進行程，再到你的原站報名。不用更換現有報名系統。';

  @override
  String get vendorRecruitmentReview => '送審不等於公開；審核確認資料是否完整，不代表取得素材授權。';

  @override
  String get vendorRecruitmentAfterApproval => '帳號核准後，登入並到投稿中心新增第一筆活動。';

  @override
  String get vendorListingExampleAction => '先看刊登範例';

  @override
  String get vendorExampleActivity => '範例活動｜週末手作市集';

  @override
  String get vendorExampleNotice => '這是示意活動，免登入。不會收藏、寫入行事曆或開啟報名網站。';

  @override
  String get vendorExampleSave => '收藏活動';

  @override
  String get vendorExampleSaveHint => '先把感興趣的活動存起來。';

  @override
  String get vendorExampleCalendarHint => '把活動日期和時間排進自己的行程。';

  @override
  String get vendorExampleOriginalSite => '前往原站報名';

  @override
  String get vendorExampleOriginalSiteHint => '使用你提供的連結，回到原站完成報名。';

  @override
  String get vendorOpenSubmissionCenter => '前往投稿中心';

  @override
  String get vendorCreateAccountDescription => '建立帳號後，活動與景點可被使用者加入行事曆、開啟導航、收藏，並透過您提供的外部連結前往報名；您也能持續更新資訊與查看互動成效。';

  @override
  String get vendorCreateAccountTitle => '您是活動主辦單位？';

  @override
  String get vendorDashboardLoadFailed => '無法載入合作廠商資料。';

  @override
  String get vendorDashboardSubtitle => '從投稿與審核，到瀏覽、收藏、導航及外部報名連結點擊，在同一工作台持續優化內容。';

  @override
  String get vendorDashboardTitle => '合作廠商工作台';

  @override
  String get vendorManageActivities => '管理活動';

  @override
  String get vendorManageAttractions => '管理景點';

  @override
  String get vendorMineShort => '我的';

  @override
  String get vendorMySubmissions => '我的投稿';

  @override
  String get vendorNextStepClickMessage => '強化開頭說明、活動亮點及圖片，讓規劃者知道值得點開的原因。';

  @override
  String get vendorNextStepClickTitle => '把瀏覽轉成興趣';

  @override
  String get vendorNextStepExposureMessage => '清楚的名稱、封面圖片與城市，能讓使用者更快找到並理解內容。';

  @override
  String get vendorNextStepExposureTitle => '先建立清楚的第一印象';

  @override
  String get vendorNextStepFirstMessage => '先從一筆完整活動開始，填妥日期、地點、圖片與報名連結。';

  @override
  String get vendorNextStepFirstTitle => '刊登第一筆內容';

  @override
  String get vendorNextStepGrowingMessage => '持續更新日期與名額，再利用轉換率改善下一筆投稿。';

  @override
  String get vendorNextStepGrowingTitle => '內容已開始帶來行動';

  @override
  String get vendorNextStepRegistrationMessage => '請確認報名網址仍有效，且報名方式與行動提示足夠清楚。';

  @override
  String get vendorNextStepRegistrationTitle => '讓報名更順暢';

  @override
  String get vendorNextStepReviewMessage => '可在此追蹤結果；通過後，所有正在規劃行程的使用者都能發現。';

  @override
  String get vendorNextStepReviewTitle => '投稿正在審核中';

  @override
  String vendorPendingReviewCount(int count) {
    return '$count 筆投稿等待審核';
  }

  @override
  String get vendorPendingReviewHint => '審核進度集中顯示於此；通過後所有使用者都能看見。';

  @override
  String vendorPositiveActions(int count) {
    return '收藏與喜歡 $count 次';
  }

  @override
  String vendorPublishedPendingMix(int published, int pending) {
    return '已公開 $published 筆・待審核 $pending 筆';
  }

  @override
  String get vendorQualityCity => '城市';

  @override
  String get vendorQualityDate => '日期';

  @override
  String get vendorQualityDescription => '說明';

  @override
  String get vendorQualityLink => '報名連結';

  @override
  String get vendorQualityLocation => '地點';

  @override
  String get vendorQualityName => '標題';

  @override
  String vendorQualityProgress(int count, int total) {
    return '投稿完整度：$count／$total';
  }

  @override
  String vendorQuarterlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '每季 NT\$$priceString';
  }

  @override
  String get vendorRecentSubmissionsEmpty => '尚未投稿，先新增第一筆活動或景點。';

  @override
  String get vendorRecentSubmissionsTitle => '近期投稿';

  @override
  String get vendorRegistrationAnalytics => '追蹤瀏覽、收藏、導航與外部報名連結點擊';

  @override
  String get vendorRegistrationDescription => '不只是刊登資訊：活動與景點可被使用者加入行事曆、開啟導航與收藏；若提供報名網址，也可直接前往外部頁面報名。';

  @override
  String get vendorRegistrationFreeStart => '可先使用免費廠商方案';

  @override
  String get vendorRegistrationRate => '點擊轉報名';

  @override
  String get vendorRegistrationTitle => '合作廠商帳號';

  @override
  String get vendorSubmissionBenefitManage => '自主管理資訊';

  @override
  String get vendorSubmissionBenefitReach => '進入使用者的行程規劃';

  @override
  String get vendorSubmissionBenefitReview => '審核狀態清楚';

  @override
  String get vendorSubmissionDescription => '讓正在安排生活的使用者看見您的活動與景點；公開後仍由原作者管理。';

  @override
  String get vendorSubmissionGuideDescription => '請填寫正確日期、地點、主辦單位與報名網址。審核後對所有人公開；後續修改會重新送審。';

  @override
  String get vendorSubmissionGuideTitle => '讓更多人發現您的活動';

  @override
  String get vendorSubmissionTitle => '投稿中心';

  @override
  String get vendorSubmitActivity => '投稿活動';

  @override
  String get vendorSubmitAttraction => '投稿景點';

  @override
  String get vendorSubmitShort => '投稿';

  @override
  String get vendorUntitledSubmission => '未命名投稿';

  @override
  String viewRemainingRecommendations(int count) {
    return '查看另外 $count 個推薦';
  }

  @override
  String get weekendEvent => '週末活動';

  @override
  String get city => '縣市';

  @override
  String get country => '國家';

  @override
  String get countryAustralia => '澳洲';

  @override
  String get countryCanada => '加拿大';

  @override
  String get countryChina => '中國';

  @override
  String get countryFrance => '法國';

  @override
  String get countryGermany => '德國';

  @override
  String get countryHongKong => '香港';

  @override
  String get countryIndia => '印度';

  @override
  String get countryIndonesia => '印尼';

  @override
  String get countryItaly => '義大利';

  @override
  String get countryJapan => '日本';

  @override
  String get countryMacau => '澳門';

  @override
  String get countryMalaysia => '馬來西亞';

  @override
  String get countryNetherlands => '荷蘭';

  @override
  String get countryNewZealand => '紐西蘭';

  @override
  String get countryPhilippines => '菲律賓';

  @override
  String get countrySingapore => '新加坡';

  @override
  String get countrySouthKorea => '韓國';

  @override
  String get countrySpain => '西班牙';

  @override
  String get countrySwitzerland => '瑞士';

  @override
  String get countryTaiwan => '台灣';

  @override
  String get countryThailand => '泰國';

  @override
  String get countryUnitedArabEmirates => '阿拉伯聯合大公國';

  @override
  String get countryUnitedKingdom => '英國';

  @override
  String get countryUnitedStates => '美國';

  @override
  String get countryVietnam => '越南';

  @override
  String get excelColumnHeaderCity => '縣市';

  @override
  String get excelColumnHeaderLocation => '地點____________________';

  @override
  String get location => '地點';

  @override
  String get mapCoordinateBackfill => '回填地圖座標';

  @override
  String get mapCoordinateBackfillFailed => '無法回填地圖座標，請稍後再試。';

  @override
  String mapCoordinateBackfillResult(int saved, int remaining, String coverage) {
    return '本次寫入 $saved 筆，剩餘 $remaining 筆，覆蓋率 $coverage%。';
  }

  @override
  String get openMap => '導航';

  @override
  String get openEventLink => '開啟連結';

  @override
  String get selectCity => '選擇城市';

  @override
  String get switchToMap => '切換為地圖';

  @override
  String get weatherClear => '晴朗';

  @override
  String get weatherDrizzle => '毛毛雨';

  @override
  String get weatherForecast => '天氣預報';

  @override
  String get weatherMaximum => '最高';

  @override
  String get weatherMinimum => '最低';

  @override
  String get weatherMist => '霧霾';

  @override
  String get weatherRain => '雨';

  @override
  String get weatherSnow => '雪';

  @override
  String get weatherTemperature => '溫度';

  @override
  String get weatherThunderstorm => '雷雨';

  @override
  String get eventMemory => '回憶';

  @override
  String get memoryAdd => '新增回憶';

  @override
  String get addRecordToMemoryHint => '新增紀錄至回憶';

  @override
  String get expandToAddRecordHint => '展開以新增紀錄';

  @override
  String get memoryAddError => '要重複新增回憶嗎';

  @override
  String get calendarMemoryOverwriteTitle => '要覆蓋既有回憶嗎？';

  @override
  String get calendarMemoryCreateAction => '新增回憶';

  @override
  String get calendarMemoryOverwriteAction => '覆蓋回憶';

  @override
  String get calendarMemorySourceUnchanged => '不會改動原行程，也不會將它標為完成。';

  @override
  String get calendarMemoryOverwriteDetails => '會以行程的名稱、日期時間、地點、說明、標籤、照片、連結及所選日期的子行程，取代既有回憶中的對應內容。這些欄位在回憶中的修改會被覆蓋。';

  @override
  String get calendarMemoryLookupFailed => '無法確認這筆行程是否已加入回憶，尚未儲存。';

  @override
  String get calendarMemoryUpdated => '已更新回憶。';

  @override
  String get memoryAddOk => '✅ 已新增回憶';

  @override
  String memoryCountForDay(int count) {
    return '$count 筆回憶';
  }

  @override
  String memoryCountForMonth(int count) {
    return '本月 $count 筆';
  }

  @override
  String memoryJourneySummary(int memoryCount, int dayCount, int cityCount) {
    return '目前載入 $memoryCount 段回憶，分布在 $dayCount 天、$cityCount 個城市';
  }

  @override
  String get memoryTrace => '回憶走廊';

  @override
  String get memoryTraceZero => '去創造更多回憶吧！';

  @override
  String get memoryNoFilterResults => '沒有符合目前篩選條件的回憶。';

  @override
  String get memoryMapCities => '城市回憶';

  @override
  String get memoryMapNoCities => '沒有符合條件的城市，試著調整搜尋或日期。';

  @override
  String get memoryNextPageFailed => '無法載入下一頁。';

  @override
  String get memoryNoPhoto => '沒有附照片';

  @override
  String get memoryPhotoAdd => '新增照片';

  @override
  String get memoryPhotoReplace => '換圖';

  @override
  String get memoryPhotoRemove => '移除照片';

  @override
  String get memoryPhotoPreviewTitle => '預覽新照片';

  @override
  String get memoryPhotoUse => '使用這張照片';

  @override
  String get memoryPhotoReadFailed => '無法讀取這張照片。';

  @override
  String get memoryPhotoMissingOriginal => '原始照片尚未載入。請重新開啟回憶再儲存，以保留原圖。';

  @override
  String get accountAlreadyExists => '帳戶已存在';

  @override
  String get accountCreate => '建立';

  @override
  String get changeAccountImage => '變更帳戶圖片';

  @override
  String get createAccountingAccount => '新增記帳帳戶';

  @override
  String get createPointsAccount => '新增積分帳戶';

  @override
  String get accountDefault => '預設';

  @override
  String accountDeleteConfirmation(String name) {
    return '刪除 $name？';
  }

  @override
  String get accountingSpeechHint => '例如：加／扣金額';

  @override
  String get accountingSpeechExample => '點一下開始說話，例如：午餐支出 120 元；薪資收入 30,000 元';

  @override
  String get accountListEmpty => '尚未建立帳戶，請先建立帳戶後再選擇。';

  @override
  String get ledgerAccountOverviewEmpty => '這個分類還沒有自己的帳戶。';

  @override
  String get ledgerAccountSearchEmpty => '找不到符合搜尋的帳戶，試試其他關鍵字。';

  @override
  String get accountListLoadFailed => '帳戶清單載入失敗，請稍後再試';

  @override
  String get ledgerQuickAccountMissing => '找不到這個帳戶，請重新選擇。';

  @override
  String get memoryExportCloudScope => '匯出從今天往前 29 天到兩年後的雲端回憶。';

  @override
  String get memoryExportDeviceScope => '匯出目前帳戶在此裝置可存取的所有回憶，不限日期。';

  @override
  String get memoryExportFiltersIgnored => '不套用目前畫面的搜尋、城市或日期篩選。';

  @override
  String get memoryExportNotBackup => '此 Excel 檔不是完整備份。';

  @override
  String get memoryExportEmpty => '沒有可匯出的回憶。';

  @override
  String get accountMaster => '總帳戶';

  @override
  String get accountName => '帳戶名稱';

  @override
  String get accountNew => '新增帳戶';

  @override
  String get accountPersonal => '個人';

  @override
  String get accountProject => '旅程';

  @override
  String get accountRecords => '記帳';

  @override
  String get accountSwitchCurrency => '切換幣別';

  @override
  String get currencyLabel => '幣別';

  @override
  String get editRecord => '編輯明細';

  @override
  String get homeInsightConnectAccounts => '選擇記帳與積分帳戶，完成行程時就能一次整理生活紀錄';

  @override
  String get quickAddAccounting => '快速記帳';

  @override
  String get recordAllCategories => '全部分類';

  @override
  String get recordCategoryArts => '美';

  @override
  String get recordCategoryBonus => '獎金';

  @override
  String get recordCategoryClothing => '衣';

  @override
  String get recordCategoryEducation => '育';

  @override
  String get recordCategoryEntertainment => '樂';

  @override
  String get recordCategoryFitness => '體';

  @override
  String get recordCategoryFood => '食';

  @override
  String get recordCategoryHousing => '住';

  @override
  String get recordCategoryIntelligence => '智';

  @override
  String get recordCategoryInvestmentIncome => '投資收入';

  @override
  String get recordCategoryOtherIncome => '其他收入';

  @override
  String get recordCategoryRefund => '退款';

  @override
  String get recordCategoryReserved => '保留項';

  @override
  String get recordCategorySalary => '薪資';

  @override
  String get recordCategoryTransportation => '行';

  @override
  String get recordCategoryUncategorized => '未分類';

  @override
  String get recordCategoryVirtue => '德';

  @override
  String get recordDate => '日期';

  @override
  String get ledgerSummaryTitle => '期間小結';

  @override
  String get ledgerSummaryScope => '小計依完整篩選結果計算，不限已載入的明細。';

  @override
  String get ledgerUndated => '未填日期';

  @override
  String get recordNetChange => '淨變化';

  @override
  String get recordPleaseConfirm => '請確認';

  @override
  String get tapToEditRecordHint => '點一下可以編輯資料';

  @override
  String get recordPrimaryCategory => '一級分類';

  @override
  String get recordSearchHint => '搜尋描述或次分類';

  @override
  String get recordSecondaryCategory => '二級分類（可留空）';

  @override
  String get recordSubmit => '送出';

  @override
  String get recordTime => '時間';

  @override
  String get recordValue => '數值';

  @override
  String get selectAccount => '選擇帳號';

  @override
  String get todayIncomeExpense => '今日收支';

  @override
  String get eventPointDecrease => '減分';

  @override
  String get eventPointIncrease => '加分';

  @override
  String get pointGroup => '團體';

  @override
  String get pointsRecord => '積分';

  @override
  String get pointsSpeechHint => '例如：加／扣積分';

  @override
  String get pointsSpeechExample => '點一下開始說話，例如：運動加分 10 點；遲到扣分 2 點';

  @override
  String get pointsUnit => '點';

  @override
  String get quickAddPoints => '快速記積分';

  @override
  String get todayPoints => '今日積分';

  @override
  String get totalPoints => '總積分';

  @override
  String get activeQuestion => '使用中';

  @override
  String get addQuestion => '新增題目';

  @override
  String get adminQuestionBank => '管理者題庫';

  @override
  String get allQuestionStatuses => '全部狀態';

  @override
  String get completedGrammarQuestion => '完整題目（請直接填入答案，例如 We are young）';

  @override
  String get customQuestionGroup => '＋自行建立分類';

  @override
  String get deactivateQuestion => '停用題目';

  @override
  String get duplicateQuestion => '相同的題目與答案已存在於你選擇的題目分類中。';

  @override
  String get editQuestion => '編輯題目';

  @override
  String get game => '遊戲';

  @override
  String get gameFailed => '未過關';

  @override
  String get gameContinue => '繼續玩';

  @override
  String get gameChoose => '選擇遊戲';

  @override
  String get gameManagement => '題庫與關卡管理';

  @override
  String get gameProgressNote => '遊玩筆記';

  @override
  String get gameResumeUnknown => '舊進度沒有記錄原題庫，請先選擇遊戲、題庫與關卡。';

  @override
  String get gameSelectionExpired => '原本的選擇已無法使用，請重新選擇遊戲、題庫與關卡。';

  @override
  String get gameBankNotDownloaded => '這組題庫尚未下載到此裝置。';

  @override
  String get gameBankNoPlayable => '這組題庫在此關卡沒有可用題目。';

  @override
  String get gameBankReadFailed => '無法讀取這組題庫。重試會保留原本的選擇。';

  @override
  String get gameLevel => '關卡';

  @override
  String get gameRoundTryAgain => '再試一次';

  @override
  String get gameRoundBackToLevels => '返回選關';

  @override
  String get gameRoundBonus => '加碼挑戰';

  @override
  String get gameRoundPracticeOnly => '離線練習・不計入正式進度';

  @override
  String get gameLevelPickerTitle => '選擇關卡';

  @override
  String get gameLevelBuiltIn => '內建關卡';

  @override
  String get gameLevelCurrent => '目前選擇';

  @override
  String get gameLevelLastPlayed => '上次遊玩';

  @override
  String get gameLevelLocked => '未解鎖';

  @override
  String get gameLevelPassed => '已通關';

  @override
  String get gameLevelCheckOnStart => '開局時確認題目';

  @override
  String get gameLevelPlayable => '可玩';

  @override
  String get gameNoRecords => '尚無遊戲紀錄';

  @override
  String get gameUnlockedLevels => '已解鎖關卡';

  @override
  String get gameHistoryAttempts => '遊玩次數';

  @override
  String get gameHistoryPasses => '通關次數';

  @override
  String get gameHistoryBest => '最高分';

  @override
  String get gameHistoryScope => '次數與分數只統計下方已載入的紀錄，不含離線練習。';

  @override
  String get gameHistoryTitle => '遊玩紀錄';

  @override
  String get gameHistoryUnknownDate => '未記錄日期';

  @override
  String get gameHistoryAppendFailed => '讀取較早的紀錄失敗。';

  @override
  String get gamePassed => '過關！';

  @override
  String get puzzleChallengePrompt => '要進行額外的語言挑戰嗎？';

  @override
  String gameProgressSummary(int passed, int total) {
    return '已通過 $passed／$total 關';
  }

  @override
  String gameRecentBestScore(String score) {
    return '近期最佳 $score';
  }

  @override
  String gameRecentPracticeSummary(int attempts, int passed) {
    return '近期練習 $attempts 次，通過 $passed 次';
  }

  @override
  String get gameScore => '分數';

  @override
  String gameScoreValue(num score) {
    return '得分：$score';
  }

  @override
  String get gameStart => '開始';

  @override
  String gameTitleScore(String game, num score) {
    return '$game（$score/100）';
  }

  @override
  String get grammarAnswerMustAppear => '完整題目中必須包含正確答案，系統才能自動建立填空位置。';

  @override
  String get grammarBaseWord => '單字原形（例如 head）';

  @override
  String get grammarQuestionHelp => '一般文法題請輸入包含答案的完整句子，例如 We are young，系統會自動把 are 變成空格。plural 分類只需輸入 head 與 heads。';

  @override
  String get inactiveQuestion => '已停用';

  @override
  String get japaneseTranslationQuestionHelp => '題目填日文，正確答案填翻譯。同一分類請至少建立 3 題。';

  @override
  String get koreanTranslationQuestionHelp => '題目填韓文，正確答案填翻譯。同一分類請至少建立 3 題。';

  @override
  String get leaveGameConfirmation => '確定要離開遊戲並返回上一頁嗎？';

  @override
  String get gameExitTitle => '離開這一局？';

  @override
  String get gameExitKeepPlaying => '繼續玩';

  @override
  String get gameExitLeave => '離開本局';

  @override
  String get gameExitRestartNotice => '本局無法從中途接續。下次遊玩會從本關開頭開始。';

  @override
  String get gameExitScoreUnavailable => '本局分數：—';

  @override
  String gameExitRoundScore(num score) {
    return '本局分數：$score';
  }

  @override
  String get localQuestionBankOnly => '本機模式只使用此裝置的個人題庫，無法讀取管理者題庫。';

  @override
  String get monominoGameTitle => '單格拼圖';

  @override
  String get myQuestionBank => '我的題庫';

  @override
  String get myQuestionBankEmpty => '你的題庫在這個等級尚無可用題目，請先新增題目。';

  @override
  String get myQuestions => '檢視我的題目';

  @override
  String get questionSearchGuidance => '先搜尋；沒有結果時可新增題目';

  @override
  String get jumpToScheduleSection => '點選會跳至近日行程區塊';

  @override
  String get jumpToAccountingSection => '點選會跳至記帳區塊';

  @override
  String get jumpToPointsSection => '點選會跳至積分區塊';

  @override
  String get newQuestionGroup => '新分類名稱';

  @override
  String get noMyQuestions => '你尚未為這個遊戲新增題目。';

  @override
  String get polyominoGameTitle => '多格拼圖';

  @override
  String get puzzleMapTitle => '地圖拼圖';

  @override
  String get question => '題目';

  @override
  String get questionAdded => '題目已加入我的題庫';

  @override
  String get questionBank => '題庫來源';

  @override
  String get questionBankInsufficient => '目前題庫在這個關卡的可用題數不足。';

  @override
  String get questionDeactivated => '題目已停用。';

  @override
  String get questionDeleted => '題目已刪除';

  @override
  String get questionExample => '題目範例';

  @override
  String get questionGroup => '題目分類';

  @override
  String get questionGroupLevelNumber => '分類後面的 level 數字（留空代表 1）';

  @override
  String get questionGroupLevelRange => 'level 數字必須介於 1 到 30。';

  @override
  String get questionHasAnswersDeleteBlocked => '這個題目已有作答紀錄，無法刪除；你可以改為停用。';

  @override
  String get questionReactivated => '題目已重新啟用。';

  @override
  String get questionStatus => '題目狀態';

  @override
  String get questionNotebookAnswers => '展開或收合答案';

  @override
  String questionNotebookLevel(int level) {
    return '從第 $level 關進入・清單包含所有關卡';
  }

  @override
  String get questionDraftPreview => '草稿預覽';

  @override
  String get questionDraftPreviewEmpty => '輸入題目或答案後，就會在這裡看到預覽。';

  @override
  String get questionEditorExamples => '編題提示與範例';

  @override
  String get questionEditorOptionalFeedback => '選填回饋';

  @override
  String questionEditorEntryLevel(int level) {
    return '從第 $level 關進入';
  }

  @override
  String get questionNotebookAllGroups => '全部分類';

  @override
  String get questionNotebookNoMatches => '沒有符合篩選的題目';

  @override
  String get questionNotebookAppendFailed => '下一頁讀取失敗。';

  @override
  String get questionStatusUpdateFailed => '題目狀態更新失敗，請稍後再試。';

  @override
  String get questionUpdated => '題目已更新';

  @override
  String get reactivateQuestion => '重新啟用題目';

  @override
  String get recordCategorySocial => '群';

  @override
  String get translationAdventureTitle => '翻譯闖關';

  @override
  String get scratchGameTitle => '積木指令';

  @override
  String get scratchMazeTitle => '積木迷宮';

  @override
  String get sentenceOrWord => '完整單字或正確句子';

  @override
  String get sentenceQuestionHelp => '只要輸入完整單字或正確句子，例如 mother 或 I love apples，系統會自動拆開並建立重新排列題目。';

  @override
  String get socialTitle => '社交情境';

  @override
  String get speakingQuestionHelp => '請輸入使用者需要朗讀的單字或句子，例如 Nice to meet you。';

  @override
  String get threeQuestionsRequired => '目前題庫在這個關卡的可用題目合計至少需要 3 題。';

  @override
  String get translationQuestionHelp => '題目填原文，正確答案填翻譯。同一分類至少建立 3 題，遊戲才能產生兩個錯誤選項。';

  @override
  String get translationTitle => '翻譯';

  @override
  String get wordSearchQuestionHelp => '題目請填英文單字，正確答案填中文意思，例如 apple／蘋果。';

  @override
  String get wordSentenceBuilderTitle => '單字與句子組合';

  @override
  String get adminUserExistingPlans => '現有使用者收費版本';

  @override
  String get adminVendorExistingPlans => '現有收費版本';

  @override
  String get businessHours => '營業時間';

  @override
  String get businessPlan => '商業企劃書';

  @override
  String get dataCleanupLocalExplanation => '本機資料不限量，可清除這台裝置上的全部個人資料。';

  @override
  String get planTitle => '企劃書標題';

  @override
  String get selectTemplate => '選擇範本';

  @override
  String get untitledPlan => '未命名企劃書';

  @override
  String vendorCurrentPlan(String plan) {
    return '目前方案：$plan';
  }

  @override
  String get vendorPlanAnalyticsUnavailable => '此方案不提供成效統計';

  @override
  String vendorPlanAnalyticsDays(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '最近 $countString 天成效統計';
  }

  @override
  String get vendorPlanCustomName => '自訂方案';

  @override
  String get vendorPlanFreeName => '免費方案';

  @override
  String get vendorPlanGrowthName => '成長方案';

  @override
  String get vendorPlanPartnerName => '合作方案';

  @override
  String get vendorViewPlans => '查看方案';

  @override
  String get privateFeatureAccessTitle => '私人功能權限';

  @override
  String get privateFeatureStockForAdmins => '也開放其他管理員使用股票';

  @override
  String get privateFeatureHandbookForAdmins => '也開放其他管理員使用 Mina 手冊';

  @override
  String get privateFeatureAccessDescription => '只有此帳號可調整。其他管理員僅能在線上使用自己的手冊，不能查看你的手冊。';

  @override
  String get privateFeatureAccessSaveFailed => '權限未能確認已儲存，請重試。';

  @override
  String get stock => '股票';

  @override
  String stockClosingPrice(String value) {
    return '收盤價：$value';
  }

  @override
  String get stockDashboardTitle => '📊 市場儀表板';

  @override
  String get stockForeignBuy => '外資買超排行';

  @override
  String get stockForeignSell => '外資賣超排行';

  @override
  String get stockReadTimeout => '載入逾時，請重試。';

  @override
  String get stockSourceCloud => '雲端資料';

  @override
  String get stockSourceBackend => '後端資料';

  @override
  String get stockLoadFailed => '股票資料載入失敗，請稍後再試。';

  @override
  String get stockNet => '淨額';

  @override
  String get stockNoData => '目前沒有可顯示的股票資料。';

  @override
  String get stockRetry => '載入最新資料';

  @override
  String get stockSelectDate => '股票日期';

  @override
  String get stockThousandLots => '仟張';

  @override
  String stockTradingVolume(String value) {
    return '成交張數：$value';
  }

  @override
  String get stockUpdateFailed => '股票更新失敗，目前仍顯示上次可用的資料。';

  @override
  String get stockUpdateInProgress => '股票資料與模型更新中，完成後會自動顯示新結果。';

  @override
  String get stockUpdateSucceeded => '股票資料與模型更新完成。';

  @override
  String get feedback => '意見回饋';

  @override
  String get feedbackContent => '內容';

  @override
  String feedbackProcessedBy(String name, String time) {
    return '由 $name 於 $time 處理';
  }

  @override
  String get feedbackPurpose => '用途';

  @override
  String get feedbackRequired => '請填寫用途與內容。';

  @override
  String feedbackSendFailed(String error) {
    return '無法送出意見回饋：$error';
  }

  @override
  String get feedbackSent => '意見回饋已送出。';

  @override
  String get statusCompleted => '已完成';

  @override
  String get statusInProgress => '進行中';

  @override
  String get statusPending => '尚未處理';

  @override
  String get acceptLegalTermsRequired => '請先同意隱私權政策與服務條款，再進行註冊。';

  @override
  String get accountDeletionCancellationPending => '取消申請正在等待管理者確認。';

  @override
  String get accountDeletionCancellationSubmitted => '取消申請已送出，等待管理者確認。';

  @override
  String get accountDeletionCancelRequest => '取消申請';

  @override
  String get accountDeletionCompleted => '刪除申請已送出，等待管理者處理。';

  @override
  String accountDeletionFailed(Object message) {
    return '刪除帳號失敗：$message';
  }

  @override
  String get accountDeletionPending => '申請中';

  @override
  String get accountDeletionPendingDescription => '刪除帳號申請正在等待管理者處理。若不再刪除帳號，可以提出取消申請。';

  @override
  String get accountDeletionRequestDescription => '申請會送給管理者審核。管理者確認後才會刪除帳號與相關資料。';

  @override
  String get accountMenuAccountDeletion => '刪除帳號';

  @override
  String get accountDeletionAdminReviewHint => '按下後送交管理員處理帳號與資料刪除。';

  @override
  String get accountMenuDataExport => '資料匯出';

  @override
  String get adminAccountDeletionCancellationConfirmed => '撤銷已確認，原刪除申請已清除。';

  @override
  String get adminAccountDeletionCancellationRequested => '使用者申請撤銷刪除帳號。';

  @override
  String get adminAccountDeletionCompleted => '帳號與相關資料已刪除。';

  @override
  String get adminAccountDeletionConfirmCancellation => '確認撤銷';

  @override
  String get agreeToLegalTermsPrefix => '我已閱讀並同意';

  @override
  String dataExportCompleted(Object path) {
    return '資料匯出完成：$path';
  }

  @override
  String dataExportFailed(Object message) {
    return '資料匯出失敗：$message';
  }

  @override
  String get dataExportIncludedPages => '下載內容包含：行事曆、回憶走廊、記帳與積分。';

  @override
  String get dataExportRequestDescription => '個人資料會下載至 Excel，不含推薦活動與推薦景點；可供下載的資料詳如 Excel。';

  @override
  String get dataExportSummarySheet => '匯出說明';

  @override
  String get exportExcel => '匯出 Excel';

  @override
  String get exportFailed => '❌ 匯出失敗';

  @override
  String get exportInProgress => '❌ 前次匯出尚在執行中';

  @override
  String get exportSuccess => '✅ 匯出成功';

  @override
  String get legalDocumentRead => '已讀';

  @override
  String get legalDocumentReadComplete => '已閱讀完畢';

  @override
  String get legalTermsConnector => '與';

  @override
  String get noEventsToExport => '❌ 沒有可匯出的活動';

  @override
  String get notSupportExport => '⚠️ 此平台尚未支援匯出';

  @override
  String get privacyPolicy => '隱私權政策';

  @override
  String get readLegalTermsRequired => '請先閱讀完隱私權政策與服務條款，再勾選同意。';

  @override
  String get requestAccountDeletion => '申請刪除帳號';

  @override
  String get requestDataExport => '申請匯出個人資料';

  @override
  String get termsOfService => '服務條款';

  @override
  String get totalIncomeExpense => '總收支';

  @override
  String get monthlyIncomeExpense => '當月收支';

  @override
  String get monthlyPoints => '當月積分';

  @override
  String get recordStatistics => '統計';

  @override
  String get viewCharts => '檢視圖表';

  @override
  String get cumulativeMonthly => '累積總額';

  @override
  String get monthlyNet => '各月淨額';

  @override
  String get lastTwelveMonths => '近 12 個月';

  @override
  String get statisticsPeriodNet => '期間淨額';

  @override
  String get statisticsAccountTotal => '帳戶完整合計';

  @override
  String get statisticsTapMonth => '點選月份即可查看數值';

  @override
  String get invalidEventDateRange => '結束日期不得早於開始日期。';

  @override
  String get eventScheduleDateUnset => '未設定日期';

  @override
  String get eventScheduleTimeUnset => '未設定時間';

  @override
  String get eventScheduleCrossDay => '跨日';

  @override
  String eventScheduleTimeAligned(String time) {
    return '原結束時間 $time 早於開始時間，已對齊為開始時間。';
  }

  @override
  String get activityPerformance => '活動成效';

  @override
  String get attractionPerformance => '景點成效';

  @override
  String get viewPerformance => '檢視成效';

  @override
  String get personalActivityPerformanceHint => '個人建立的活動成效';

  @override
  String get personalActivityPerformanceTitle => '個人活動成效';

  @override
  String get personalAttractionPerformanceHint => '個人建立的景點成效';

  @override
  String get personalAttractionPerformanceTitle => '個人景點成效';

  @override
  String get performanceActive => '尚未到期';

  @override
  String get performanceExpiryMonth => '到期月份';

  @override
  String get performanceOverview => '互動總覽';

  @override
  String get performanceContents => '內容明細';

  @override
  String get performancePeriodHint => '選擇月份只顯示該月到期內容；「尚未到期」顯示所有未到期內容並清除月份。數據為累計互動。';

  @override
  String get performanceNoExpiry => '未設定到期日';

  @override
  String get performanceSearchHint => '名稱或縣市';

  @override
  String get performanceHideZeroHint => '尚未有統計資料的不顯示。';

  @override
  String get performanceTimeout => '查詢逾時，請重試或縮小搜尋範圍。';

  @override
  String get statisticsNoData => '沒有資料可顯示';

  @override
  String get performanceMetricShareHint => '佔比：此筆／篩選總計';

  @override
  String performanceMetricShareLabel(String metric) {
    return '$metric，此筆數值／篩選總計';
  }

  @override
  String get performanceMetricShareExplanation => '分子是此筆數值，分母是目前月份與搜尋條件下，同一指標的總計。例如 25／100 代表佔 25%；不代表獨立訪客人數。';

  @override
  String get recommendationReport => '檢舉內容';

  @override
  String get recommendationReportCopyright => '侵害著作權';

  @override
  String get recommendationReportInappropriate => '不當內容';

  @override
  String get recommendationBlockAuthor => '封鎖投稿者';

  @override
  String get recommendationBlockExplanation => '隱藏這位投稿者的推薦內容。您可以在帳號安全解除封鎖。';

  @override
  String get recommendationReportExplanation => '送出檢舉後，這筆內容會暫時不公開，等待管理員重新審核。';

  @override
  String get recommendationModerationFailed => '無法完成這次操作，請再試一次。';

  @override
  String get recommendationAuthorBlocked => '已封鎖投稿者。';

  @override
  String get recommendationReportSent => '已檢舉。內容已暫停公開，等待重新審核。';

  @override
  String get recommendationReports => '內容檢舉';

  @override
  String get recommendationBlockedAuthors => '已封鎖的投稿者';

  @override
  String get recommendationSubmissionRightsReminder => '正文、封面與子活動素材請使用原創或已獲准公開使用的內容。署名或附上原站連結不能取代授權。審核只確認投稿資料是否完整，不代表已確認授權。';

  @override
  String get recommendationAuthorUnpublish => '改為未公開';

  @override
  String get recommendationAuthorUnpublishHint => '這會將投稿從公開推薦下架，但不會刪除內容。若要再次公開，須由管理員重新審核。';

  @override
  String get recommendationAuthorUnpublished => '已將投稿改為未公開。';

  @override
  String get recommendationAuthorUnpublishFailed => '目前無法將投稿改為未公開，請稍後再試。';

  @override
  String get recommendationPrivateSubmissionHint => '這筆投稿目前不對外公開。';

  @override
  String get recommendationDismissReport => '結案';

  @override
  String get recommendationUnblock => '解除封鎖';

  @override
  String get recommendationReusePermission => '公開再利用依據';

  @override
  String get recommendationReuseHelp => '請記錄原始來源、商用再利用的依據及署名。內容審核須另外通過。';

  @override
  String get recommendationReuseEvidence => '來源網址與授權依據，或僅整理事實的說明';

  @override
  String get recommendationReuseCredit => '顯示給讀者的來源與署名';

  @override
  String get recommendationReuseApprovalRequired => '請先確認這筆內容的公開再利用依據，再發布。';

  @override
  String get recommendationReuseRequired => '必填';

  @override
  String get recommendationRevokeReuse => '撤回再利用許可';

  @override
  String get recommendationPostingSuspended => '暫時不能投稿，請聯繫管理員。';

  @override
  String get recommendationPostingSuspensions => '暫停投稿名單';

  @override
  String get recommendationSuspendPosting => '暫停投稿資格';

  @override
  String get recommendationRestorePosting => '恢復投稿資格';

  @override
  String get recommendationKeepUnpublished => '維持未公開';

  @override
  String get recommendationRepublish => '重新公開';

  @override
  String get recommendationManualReviewExplanation => '轉為一般內容審核前，請清空正文、封面和子活動，只保留基本活動資料與原站連結。儲存後仍未公開。若要保留素材，請沿用再利用審核。';

  @override
  String get recommendationManualReviewCleanDraftRequired => '仍有正文、封面或子活動，無法轉為一般內容審核。請移除後重試，或沿用再利用審核。';

  @override
  String get recommendationKeepReuseReview => '保留再利用審核';

  @override
  String get recommendationManualReview => '改走一般內容審核';

  @override
  String get puzzleMapCredits => '地圖來源與授權';

  @override
  String get puzzleMapChanges => 'Life Pilot 將原圖轉為 PNG、加入署名，並在遊戲中分割為拼圖片。改圖採相同授權。';

  @override
  String get puzzleMapOriginal => '在 Wikimedia Commons 查看原圖';

  @override
  String get puzzleMapDownload => '下載改圖 PNG';

  @override
  String get puzzleMapDownloadFailed => '無法匯出地圖。';

  @override
  String get recommendationAlreadyReported => '這筆內容已由你檢舉過。';

  @override
  String get recommendationReviewLoadMore => '載入下一頁檢舉';

  @override
  String get recommendationReviewVersionChanged => '內容已變更，檢舉仍待審。請重新查看最新內容，再確認是否公開。';

  @override
  String get recommendationMaterialsReviewHint => '請核對正文、封面及子活動資料是否完整，沒有素材也可如實確認。這不是授權認證；如需再利用授權，發布前仍須有相應依據。';

  @override
  String recommendationReviewSource(String value) {
    return '來源：$value';
  }

  @override
  String get recommendationReviewNoImportSource => '未標記為匯入內容';

  @override
  String recommendationReviewCredit(String value) {
    return '公開署名：$value';
  }

  @override
  String get recommendationReviewCreditMissing => '尚未填寫';

  @override
  String get recommendationReviewSourceHint => '發布前請核對來源與署名是否相符。署名不能取代授權。';

  @override
  String get recommendationReviewSourceUnavailable => '目前無法取得來源與署名欄位。';

  @override
  String recommendationReviewAcquisition(String value) {
    return '來源取得狀態：$value';
  }

  @override
  String get recommendationReviewAcquisitionVerified => '目前已核准取得，不代表可公開再利用';

  @override
  String get recommendationReviewAcquisitionProvisional => '暫行開放，取得與暫存依據未確認';

  @override
  String get recommendationReviewAcquisitionNotAllowed => '目前未核准取得或來源已停用';

  @override
  String get recommendationReviewAcquisitionUnknown => '目前無法取得此狀態';

  @override
  String get eventRefreshSourceResults => '來源更新結果';

  @override
  String get eventRefreshSourceResultsHint => '顯示本次實際嘗試的來源。讀到指解析後的活動；未確認不代表一定沒寫入。';

  @override
  String get eventRefreshSourceReadFailed => '讀取失敗';

  @override
  String get eventRefreshSourceWriteUnconfirmed => '處理未完成';

  @override
  String get eventRefreshSourceEmpty => '沒有可匯入的活動';

  @override
  String get eventRefreshSourceSucceeded => '讀取完成';

  @override
  String eventRefreshSourceFetched(String value) {
    return '讀到 $value';
  }

  @override
  String eventRefreshSourceInserted(String value) {
    return '新增 $value';
  }

  @override
  String eventRefreshSourceDuplicates(String value) {
    return '去重 $value';
  }

  @override
  String eventRefreshSourceRejected(String value) {
    return '略過 $value';
  }

  @override
  String eventRefreshSourceFailedCount(String value) {
    return '失敗或未確認 $value';
  }

  @override
  String get recommendationReviewBody => '已核對正文';

  @override
  String get recommendationReviewCover => '已核對封面';

  @override
  String get recommendationReviewSubEvents => '已核對子活動的文字與圖片';

  @override
  String get recommendationExternalCoverLinkOnly => '外部封面不內嵌；如有原站連結，請到原站查看。';

  @override
  String get copyrightContact => '著作權通知與回復窗口';

  @override
  String get darkNotebookMode => '深色手帳模式';

  @override
  String get recommendationNoMatches => '沒有符合目前篩選的推薦。';

  @override
  String get recommendationFavorite => '收藏';

  @override
  String get recommendationOpenSource => '開啟原站';

  @override
  String get ledgerCurrentFilters => '目前篩選';

  @override
  String get ledgerSourceSchedule => '行程';

  @override
  String get ledgerAllAccountEntries => '帳戶全部明細';

  @override
  String get ledgerAccountFilteredEntries => '帳戶明細 · 依目前篩選';

  @override
  String get ledgerAllDates => '所有日期';

  @override
  String get ledgerFilterDates => '篩選日期';

  @override
  String get ledgerClearDates => '清除日期';

  @override
  String get ledgerApplyDates => '套用';

  @override
  String get ledgerLoadMore => '載入更多';

  @override
  String get ledgerNextPageFailed => '下一頁未載入';

  @override
  String get ledgerClearFilters => '清除全部篩選';

  @override
  String get ledgerNoRecords => '還沒有紀錄';

  @override
  String get ledgerNoFilterMatches => '沒有符合目前篩選的紀錄';

  @override
  String get ledgerEntryCurrency => '本筆幣別';

  @override
  String get ledgerAccountMainCurrency => '帳戶主幣別';

  @override
  String get ledgerMainCurrencyUnavailable => '未取得';

  @override
  String get ledgerNewMainCurrency => '新主幣別';

  @override
  String get ledgerCurrencyCodeSearch => '搜尋幣別代碼';

  @override
  String get ledgerCurrencyNoMatches => '沒有符合的幣別';

  @override
  String get ledgerRecordBackToToday => '回到今天';

  @override
  String get ledgerDiscardUnsentProposal => '放棄未送出的提案';

  @override
  String get ledgerAmountInvalid => '請輸入大於 0 的金額。';

  @override
  String get ledgerPointsInvalid => '請輸入大於 0 的整數點數。';

  @override
  String get ledgerPointsProposalLimit => '點數超過這個方向的提案上限。';

  @override
  String get ledgerDeleteEntireAccount => '刪除整個帳戶？';

  @override
  String get ledgerKeepAccount => '保留帳戶';

  @override
  String get ledgerAccountDeviceOnly => '僅此裝置 · 未共享';

  @override
  String get ledgerDeleteAccountImpact => '帳戶將停用並從總覽移除，原有明細不會被刪除。';
}
