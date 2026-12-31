// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get adminNewAccountStorageDefault => '新規個人アカウントの既定の保存先';

  @override
  String get adminNewAccountStorageGuide => '保存すると今後作成する個人アカウントにのみ適用されます。既存のアカウント、選択済みの保存先、事業者アカウントは変わりません。';

  @override
  String get newAccountStorageGuide => 'ユーザーメニューのデータ保存先から、クラウドから端末へ移すには「この端末」、戻すには「クラウド」を選んで確認してください。移行には接続が必要で、移行先のプランと上限が適用されます。端末のデータは自動同期されません。';

  @override
  String get offlineModeLabel => 'オフライン';

  @override
  String get offlineImageUnavailable => 'この写真はオフラインでは表示できません。';

  @override
  String get offlineCopyAddress => '住所をコピー';

  @override
  String get offlineCopyLink => 'リンクをコピー';

  @override
  String get offlineReferenceCopied => 'クリップボードにコピーしました';

  @override
  String get eventReferenceCopied => 'コピーしました';

  @override
  String get offlineUseDevice => 'この端末をオフラインで使う';

  @override
  String get offlineSetPin => 'オフライン PIN の設定・再設定';

  @override
  String get offlineSetupHint => '8～12 桁の数字を設定してください。有効期間は最長 7 日間で、有料プランの期限を超えません。';

  @override
  String get offlinePin => 'オフライン PIN';

  @override
  String get offlineConfirmPin => 'オフライン PIN の確認';

  @override
  String get offlineUnlockFailed => 'PIN が違うか、一時的にロックされているか、オフラインの有効期限が切れています。';

  @override
  String get offlinePinSaved => 'オフライン PIN をこの端末に保存しました。ログアウトや保存先の切り替えで PIN は消えません。解除には「この端末」と有効なオフライン利用権限が必要です。';

  @override
  String get offlineNoEligibleAccounts => '現在この端末でオフライン解除できるアカウントはありません。';

  @override
  String get offlinePinSetupDirections => 'PIN の設定や再設定は、同じアプリまたはブラウザーでオンラインでログインしてから、「ユーザー選択 → 保存先」で「このデバイス」を選び、「オフライン PIN の設定・再設定」を開いてください。';

  @override
  String get offlineLockSwitch => 'ロックしてアカウントを切り替える';

  @override
  String get offlineOnlineSwitch => 'ログイン画面に戻る（オフライン利用を維持）';

  @override
  String get offlineWorkspaceHint => 'オフラインで利用中です。変更はこの端末だけに保存されます。';

  @override
  String get offlineReconnectHint => '接続が戻ったら、アカウントのパスワードで再度ログインしてください。';

  @override
  String get offlineSetupFailed => 'オフライン PIN を保存できませんでした。アカウント、通信、端末プランを確認してください。';

  @override
  String get offlineInvalidValue => '有効な値を入力してください。';

  @override
  String get subscriptionLocalFreeName => '端末無料プラン';

  @override
  String get subscriptionLocalFreeFeature => '端末のデータは無料で追加・編集できます。他の端末には自動で同期されません。';

  @override
  String get registrationStorageExplanation => '新しい個人アカウントの既定の保存先は管理者が設定します。ログイン後、「設定 → データの保存先」で確認または変更できます。';

  @override
  String get homeUnfinishedPastSchedules => '過去3日間の未完了の予定';

  @override
  String get stockRunSelectedDate => '選択した日を処理';

  @override
  String get stockRunSelectedDateHint => '選択した日だけを処理します。他の日付のデータは削除されません。';

  @override
  String get noMoreData => 'これ以上のデータはありません';

  @override
  String get ledgerDeclineShare => '閲覧をやめる';

  @override
  String get ledgerDeclineShareExplanation => 'この共有アカウントを閲覧できなくなります。元のデータは削除されません。';

  @override
  String get ledgerDeclineShareConfirm => 'この共有アカウントの閲覧をやめますか？';

  @override
  String get ledgerStopSharing => '共有を停止';

  @override
  String get ledgerStopSharingConfirm => 'このアカウントの共有を停止しますか？';

  @override
  String get ledgerAllowProposalsConfirm => 'このユーザーに変更提案の送信を許可しますか？';

  @override
  String get ledgerStopProposalsConfirm => '変更提案の受け付けを停止しますか？未審査の提案は却下されます。';

  @override
  String get ledgerAllowImageChanges => '画像の変更を許可';

  @override
  String get ledgerStopImageChanges => '画像変更の権限を停止';

  @override
  String get ledgerAllowImageChangesConfirm => '相手が承認なしでアカウント画像を直接変更できるようにしますか？';

  @override
  String get ledgerStopImageChangesConfirm => '相手の画像変更権限を停止しますか？';

  @override
  String get sharedLedgerStatisticsUnavailable => '共有アカウントの統計はまだ利用できません。管理者にお問い合わせください。';

  @override
  String get sharedLedgerStatisticsLoadFailed => '共有アカウントの統計を読み込めませんでした。';

  @override
  String get adminReactivateAccount => 'アカウントを復元';

  @override
  String get adminAccountReactivated => 'アカウントを復元しました。再度ログインできます。';

  @override
  String get adminAccountReactivationPurgeStarted => '完全削除が始まっているため、復元できません。';

  @override
  String get previewAccountImage => 'アカウント画像をプレビュー';

  @override
  String get accountImageMissing => 'カバー画像は未設定です。';

  @override
  String get accountImageReadFailed => 'このカバー画像を読み込めませんでした。';

  @override
  String get accountImageChangeFailed => 'カバーを変更できませんでした。元の画像はそのままです。';

  @override
  String get ledgerSharedAccount => '共有アカウント';

  @override
  String get accountPurgeMoreFiles => '一部のファイルを削除しました。アカウントは無効のままです。削除を再実行してください。';

  @override
  String get accountPurgeInProgress => '削除処理中です。しばらくしてから再試行してください。';

  @override
  String get adminDisableAccount => 'アカウントを無効化';

  @override
  String get adminDisabledAccounts => '無効なアカウント';

  @override
  String get accountDisabled => 'このアカウントは使用できません。';

  @override
  String get ledgerSubmitProposal => '変更提案を送信';

  @override
  String get ledgerProposalSent => '提案を送信しました。共有者の審査待ちです。';

  @override
  String get ledgerStopProposals => '変更提案の受付を停止';

  @override
  String get ledgerApproveProposal => '提案を承認';

  @override
  String get ledgerRejectProposal => '提案を却下';

  @override
  String get ledgerShareAccount => 'アカウントを共有';

  @override
  String get ledgerSharedWithMe => '共有されたアカウント';

  @override
  String get ledgerAllowProposals => '変更の提案を許可';

  @override
  String get ledgerPendingProposals => '審査待ちの提案';

  @override
  String get adminSpecialAuthorization => '特別権限を追加';

  @override
  String get adminSpecialAuthorizationFee => '料金（台湾ドル、0 は無料）';

  @override
  String get viewFeedbackScreenshots => 'スクリーンショットを表示';

  @override
  String get noFeedbackScreenshots => 'スクリーンショットはありません';

  @override
  String get refreshList => '一覧を再読み込み';

  @override
  String get cloudDeleteUnconfirmedLocalCopyKept => 'クラウドの削除結果を確認できないため、この端末のコピーを保持しました。転送を繰り返さず、再読み込みして管理者に結果の確認を依頼してください。';

  @override
  String get cloudZeroHistoryTransferWarning => 'クラウドプランでは個々の回答を保存しません。回答は転送せず、転送成功後に端末のコピーを削除します。ゲームのスコアと進捗は転送されます。';

  @override
  String cloudHistoryOmitted(int count) {
    return 'クラウドへ移行しました。プランに従い回答履歴 $count 件を除外しました。';
  }

  @override
  String get billingCycle => '支払い周期';

  @override
  String get billingMonthly => '月払い';

  @override
  String get billingQuarterly => '四半期払い';

  @override
  String billingMonthlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '月額 NT\$$priceString';
  }

  @override
  String get billingPeriodPrice => '1期間の料金（TWD）';

  @override
  String get cloudAnswerRetention => 'クラウド回答履歴の保存日数（0＝保存しない）';

  @override
  String get answerHistoryNotRetained => 'クラウド回答履歴は保存しません';

  @override
  String get coreQuotaExplanation => '予定、家計明細、ポイント明細、思い出には、それぞれ個別の上限があります。';

  @override
  String get coreQuotaWithoutPoints => '予定、家計明細、思い出には、それぞれ個別の上限があります。';

  @override
  String get localImagesDeviceOnly => '端末の画像は端末容量を使用します。クラウド画像容量は含まれません。';

  @override
  String get cloudSubmissionExplanation => '端末保存を選んでも、イベントやスポットはクラウドに投稿されます。投稿件数の上限はクラウドプランによって決まり、期限が切れていない投稿だけを数えます。';

  @override
  String get cloudPlanSubmissionQuotaExplanation => 'イベントとスポットには別々の投稿上限があり、期限が切れていない投稿だけを数えます。';

  @override
  String get localFreeCloudSubmissionExplanation => 'ほかに有効なクラウド利用権がない場合は、適用されるクラウド無料プランの上限に従います。';

  @override
  String get activeEventSubmissions => '期限前のイベント投稿';

  @override
  String get activePlaceSubmissions => '期限前のスポット投稿';

  @override
  String get subscriptionConfigurationMissing => '適用される利用枠が未設定です。閲覧のみ可能で、追加・編集・削除はできません。管理者にお問い合わせください。';

  @override
  String get recordInputInvalid => '説明と 0 より大きい値を入力してください。';

  @override
  String get recordTextInvalid => '形式が正しくありません。説明、+ または -、0 以外の数値（小数点以下4桁まで）を入力してください。例：昼食-120；給与+30000。まだ保存されていません。';

  @override
  String get pointRecordTextInvalid => '形式が正しくありません。0 以外の整数を入力してください。例：運動+10；遅刻-2。各項目を確認してください。まだ保存されていません。';

  @override
  String get localSubscriptionRequiredForChanges => 'ローカルプランは未有効です。閲覧と削除のみできます。契約後、管理者に有効化を依頼してください。';

  @override
  String get quotaNotLimited => '制限なし';

  @override
  String get subscriptionLocalPaidExpiryFallback => '有料プランの終了後も、適用できる端末無料プランがあれば、そのプランで端末データを追加・編集できます。';

  @override
  String get subscriptionCurrentLocalInactive => '現在の保存先：この端末（ローカルプラン未契約）';

  @override
  String get subscriptionCurrentLocalPromotion => '現在の保存先：この端末（キャンペーン期間中）';

  @override
  String get dataStorageLocalPromotionNoSubscription => 'キャンペーン期間中は一時的に利用できます。ローカルプラン未契約の場合、終了後は閲覧と削除のみ可能です。';

  @override
  String get accountNoLongerAvailable => 'このアカウントは削除されたか、ログインの有効期限が切れました。もう一度ログインしてください。';

  @override
  String get accessDenied => 'アクセス権限がありません';

  @override
  String get activityName => 'アクティビティ名';

  @override
  String get add => '追加';

  @override
  String get ageMax => '最大年齢';

  @override
  String get ageMin => '最低年齢';

  @override
  String get ai => 'AIアシスタント';

  @override
  String get alarmUpdateFailed => 'リマインダーを設定できませんでした。しばらくしてからもう一度お試しください';

  @override
  String get alarmSettingsSavedDeviceNotUpdated => 'リマインダー設定は保存されましたが、この端末の通知を更新できませんでした。';

  @override
  String get alarmDialogTitle => '予定のリマインダー設定';

  @override
  String get alarmNoReminder => '通知しない';

  @override
  String get alarmRetryDeviceUpdate => '通知を再試行';

  @override
  String get allCities => 'すべての都市';

  @override
  String get alreadyStarted => '開始済み';

  @override
  String get amountLabel => '値';

  @override
  String get answerExample => '答えの例';

  @override
  String get answerHere => 'ここに回答';

  @override
  String get answerOptions => '回答選択肢';

  @override
  String get answerOptionsHint => '選択肢はカンマで区切ってください';

  @override
  String get appTitle => '生活ナビゲーション';

  @override
  String get askAdministrator => '管理者に依頼';

  @override
  String get askAdministratorDescription => 'メールアプリで依頼を送信します。管理者が処理後に返信します。';

  @override
  String get back => '戻る';

  @override
  String get blocklyEditor => 'Blockly エディター';

  @override
  String get scratchToolbox => 'ブロックの道具箱';

  @override
  String get scratchDraft => 'コマンドの下書き';

  @override
  String get scratchTryRun => '試しに実行';

  @override
  String get scratchBackToBoard => '盤面に戻る';

  @override
  String get scratchClearDraft => '下書きを消去';

  @override
  String get scratchClearConfirmation => '並べたコマンドを消去しますか？盤面とスコアは変わりません。';

  @override
  String get scratchPreparing => 'コマンドを準備中…';

  @override
  String get scratchRunning => '実行中…';

  @override
  String get scratchRunFailed => 'コマンドを実行できませんでした。下書きは保持されています。';

  @override
  String get cancel => 'キャンセル';

  @override
  String get cancelAlarm => 'アラームキャンセル';

  @override
  String get captureScreen => '画面をキャプチャ';

  @override
  String get categoryLabel => '分類';

  @override
  String get check => '確認';

  @override
  String get checkPath => '経路を確認';

  @override
  String get choosePhoto => '写真を選択';

  @override
  String get clear => 'クリア';

  @override
  String get clickHereToSeeMore => 'もっと見る';

  @override
  String get close => '閉じる';

  @override
  String get maximizeWindow => 'ウィンドウを最大化';

  @override
  String get restoreWindow => 'ウィンドウを元に戻す';

  @override
  String get resizeWindow => 'ドラッグしてサイズを変更';

  @override
  String get expandSection => '展開';

  @override
  String get collapseSection => '折りたたむ';

  @override
  String get addAccountingDetail => '家計簿明細を追加';

  @override
  String get addPointDetail => 'ポイント明細を追加';

  @override
  String get completeAndReview => '完了して振り返る';

  @override
  String get confirm => '確定';

  @override
  String get confirmDelete => '削除しますか';

  @override
  String congratulationsScore(num score) {
    return 'おめでとう！スコア：$score';
  }

  @override
  String get continueLabel => '続行';

  @override
  String continueLevel(int level) {
    return 'ステージ$levelを続ける';
  }

  @override
  String get correctAnswer => '正解';

  @override
  String get gameAnswerCorrect => '正解！';

  @override
  String get gameAnswerIncorrect => 'もう一度見てみよう';

  @override
  String gameAnswerSelected(String answer) {
    return 'あなたの答え：$answer';
  }

  @override
  String get coverPhotoOptional => 'カバー写真（任意）';

  @override
  String get create => '作成';

  @override
  String get dataCleanupAction => '超過分または全データを確認して整理';

  @override
  String get dataCleanupByDate => '日付で個人データを整理';

  @override
  String get dataCleanupChooseModules => '整理するモジュールを選択';

  @override
  String get dataCleanupRemindersFailed => 'この端末の一部のリマインダーを取り消せませんでした。';

  @override
  String get ledgerCurrencySaveFailed => '口座の基準通貨を変更できませんでした。';

  @override
  String get ledgerCurrencyRefreshFailed => '基準通貨は保存されましたが、口座の集計を更新できませんでした。';

  @override
  String get ledgerIdentityRefreshFailed => '口座は保存されましたが、一覧を更新できませんでした。再読み込みしてください。';

  @override
  String get ledgerAccountCurrencyHistory => 'メイン通貨を変更しても、既存の明細の金額や通貨は変わりません。';

  @override
  String get dataCleanupRefreshFailed => 'データは削除されましたが、関連画面を更新できませんでした。';

  @override
  String get ledgerAccountCreated => '口座を作成しました';

  @override
  String get dataCleanupGameHistory => 'ゲーム履歴';

  @override
  String get dataCleanupGameProgressWarning => 'ゲーム履歴を削除すると、進行状況に影響する場合があります。';

  @override
  String get dataCleanupDateNothing => '指定した日付に一致するデータはありません。';

  @override
  String get dataCleanupBeforeDate => '基準日（当日を除く）';

  @override
  String get dataCleanupPreviewFailed => 'プレビューを読み込めませんでした。データは削除されていません。';

  @override
  String get dataCleanupRecordsRemoved => '削減する件数';

  @override
  String get dataCleanupMonthlyRollups => '作成・更新する月次合計';

  @override
  String get dataCleanupMonthlyRollupHint => '帳簿を整理すると、口座と通貨ごとの月別純増減のみが残ります。';

  @override
  String get dataCleanupCutoffExcluded => 'この日より前のデータが対象です。';

  @override
  String get dataCleanupIrreversible => '削除は取り消せません。';

  @override
  String dataCleanupDateDone(int reclaimed, int monthly) {
    return '$reclaimed 件のデータを削減し、$monthly 件の月間合計を保存または更新しました。';
  }

  @override
  String get dataCleanupDateChanged => 'データが変わりました。もう一度プレビューしてください。';

  @override
  String get dataCleanupDateUnavailable => 'クラウドの日付指定整理はまだ利用できません。';

  @override
  String get dataCleanupAll => 'すべて削除';

  @override
  String get dataCleanupAllConfirm => '選択した保存先の個人データをすべて削除しますか？元に戻せません。';

  @override
  String get dataCleanupConfirmTitle => '削除の確認';

  @override
  String get dataCleanupExcess => '超過分を削除';

  @override
  String get dataCleanupExcessConfirm => '現在の上限を超えたデータのみ削除しますか？元に戻せません。';

  @override
  String get dataCleanupFailed => 'データ整理に失敗しました';

  @override
  String get dataCleanupNoOverage => '現在、上限を超えたクラウドデータはありません。';

  @override
  String get dataCleanupSuccess => 'データ整理が完了しました';

  @override
  String get dataCleanupTargetEmail => 'ユーザー Email（空欄は自分）';

  @override
  String get dataCleanupTitle => 'データ整理';

  @override
  String get dataClearLocalAction => '端末データを削除';

  @override
  String get dataClearLocalConfirm => 'この端末の個人データをすべて完全に削除します。元に戻せません。削除後、クラウドへの切り替えを再試行できます。続行しますか？';

  @override
  String get dataClearLocalFailed => '端末データを削除できませんでした。後でもう一度お試しください。';

  @override
  String get dataClearLocalSuccess => '端末データを削除しました';

  @override
  String get dataClearLocalTitle => '端末データを削除';

  @override
  String get dataMoveToLocal => 'クラウドデータをこのデバイスへ移動';

  @override
  String get dataMoveToLocalConfirm => 'コピーと検証後にクラウドから削除され、このデバイス、ブラウザ、現在のブラウザプロファイルでのみ表示されます。別の環境には自動表示されず、サイトデータを消去すると永久に失われる可能性があります。続行しますか？';

  @override
  String get dataMoveToLocalFailed => '一部のデータを移動できなかったため、クラウドの元データを保持しました。';

  @override
  String get dataMoveToLocalSuccess => 'クラウドデータをこのデバイスへ移動しました。';

  @override
  String get dateClear => '日付をクリア';

  @override
  String get days => '日';

  @override
  String get delete => '削除';

  @override
  String get deleteError => '削除失敗';

  @override
  String get ledgerRecordDeleted => '明細を削除しました。';

  @override
  String deleteNumberedItem(int number, String name) {
    return '$number 番目の「$name」を削除しますか？';
  }

  @override
  String get deleteOk => '✅ 削除完了';

  @override
  String get description => '説明';

  @override
  String get discardChanges => '変更を破棄';

  @override
  String get dislike => '嫌い';

  @override
  String get downloaded => '✅ ダウンロード済み';

  @override
  String get edit => '編集';

  @override
  String get email => 'メールアドレス';

  @override
  String get emailAlreadyInUse => 'このメールアドレスは既に登録されています。';

  @override
  String get emailNotConfirmed => 'メールアドレスが確認されていません';

  @override
  String get emailRateLimitExceeded => '確認メールの送信回数が多すぎます。しばらくしてからもう一度お試しください。';

  @override
  String get endDate => '終了日';

  @override
  String get endsToday => '開始済み、本日終了';

  @override
  String get endTime => '終了時間';

  @override
  String get englishRpgAdventureTitle => '英語 RPG アドベンチャー';

  @override
  String get enterAnswer => '回答を入力';

  @override
  String get excelColumnHeaderActivityName => 'アクティビティ名_______________________';

  @override
  String get excelColumnHeaderAgeMax => '最大年齢';

  @override
  String get excelColumnHeaderAgeMin => '最低年齢';

  @override
  String get excelColumnHeaderDescription => '説明______';

  @override
  String get excelColumnHeaderEndDate => '終了日__';

  @override
  String get excelColumnHeaderEndTime => '終了時間';

  @override
  String get excelColumnHeaderFee => '料金';

  @override
  String get excelColumnHeaderId => 'アクティビティ id_______________________';

  @override
  String get excelColumnHeaderIsFree => '無料 ?';

  @override
  String get excelColumnHeaderIsOutdoor => '屋外 ?';

  @override
  String get excelColumnHeaderKeywords => 'キーワード_______________________';

  @override
  String get excelColumnHeaderMasterUrl => 'アクティビティ url_______________________';

  @override
  String get excelColumnHeaderPriceMax => '最高価格';

  @override
  String get excelColumnHeaderPriceMin => '最低価格';

  @override
  String get excelColumnHeaderSponsor => '主催者';

  @override
  String get excelColumnHeaderStartDate => '開始日期__';

  @override
  String get excelColumnHeaderStartTime => '開始時間';

  @override
  String get externalLinkOpenFailed => 'リンクを開けませんでした。しばらくしてからもう一度お試しください';

  @override
  String get fee => '料金';

  @override
  String get free => '無料';

  @override
  String get go => '移動';

  @override
  String get calendarChooseMonth => '年月を選択';

  @override
  String get calendarPreviousYear => '前年';

  @override
  String get calendarNextYear => '翌年';

  @override
  String get calendarBrowsingMonth => '表示中';

  @override
  String get calendarThisMonth => '今月';

  @override
  String get calendarBackToThisMonth => '今月に戻る';

  @override
  String get hint => 'ヒント';

  @override
  String get indoor => '屋内';

  @override
  String get invalidEmail => 'メールアドレスの形式が正しくありません';

  @override
  String get isFree => '無料 ？';

  @override
  String get isOutdoor => '屋外 ?';

  @override
  String get keywords => 'キーワード';

  @override
  String get like => '好き';

  @override
  String get loading => '読み込み中…';

  @override
  String get loadingSections => 'セクションを読み込み中…';

  @override
  String get manualEntry => '手動追加';

  @override
  String get masterUrl => 'リンク';

  @override
  String get eventPlaceLink => '場所とリンク';

  @override
  String get eventPlaceLinkAdd => '場所またはリンクを追加';

  @override
  String get eventPlaceLinkSet => 'リンク入力済み';

  @override
  String get eventPlaceLinkClearAddress => '住所を消去';

  @override
  String get eventPlaceLinkClearLink => 'リンクを消去';

  @override
  String get eventPlaceLinkUnrecognized => 'リンクの形式を認識できません。入力した文字は保持されます。';

  @override
  String get month => '月';

  @override
  String get moreActions => 'その他';

  @override
  String get networkError => '接続できません。ネットワークを確認してもう一度お試しください。';

  @override
  String get verifyingAccount => 'アカウントを確認しています…';

  @override
  String get adminPricingDeleteCheckFailed => 'このプランを削除できるか確認できませんでした。再試行してください。';

  @override
  String get accountVerificationFailed => 'アカウントを確認できませんでした。再試行してください。';

  @override
  String get subscriptionLoadFailed => 'プラン情報を読み込めませんでした。再試行してください。';

  @override
  String get next => '次へ';

  @override
  String nextFreeHour(String startTime, String endTime) {
    return '今日 $startTime～$endTime は予定なし';
  }

  @override
  String get nextMonth => '来月';

  @override
  String get noData => 'データがありません';

  @override
  String get noEmailError => 'メールアドレスを入力してください';

  @override
  String get noInfoAvailable => '利用可能な情報はありません。';

  @override
  String get noPipes => 'パイプがありません';

  @override
  String get notFilled => '未入力';

  @override
  String get notSupportUpload => '⚠️ アップロードはサポートされていません';

  @override
  String ongoingUntil(String date) {
    return '$dateまで開催中';
  }

  @override
  String get openChatGPT => 'ChatGPTを開く';

  @override
  String get outdoor => '屋外';

  @override
  String get parsing => '解析する';

  @override
  String get pay => '支払う';

  @override
  String get postText => '全文を掲載してください';

  @override
  String get previous => '前へ';

  @override
  String get previousMonth => '先月';

  @override
  String priceEarningsRatio(String value) {
    return 'PER：$value';
  }

  @override
  String get priceMax => '最高価格';

  @override
  String get priceMin => '最低価格';

  @override
  String get publishedContentDeleteAdminOnly => '公開済みの情報を削除できるのは管理者のみです。編集して保存すると審査待ちに戻ります。';

  @override
  String get previouslyPublishedContentDeleteAdminOnly => 'この情報は以前公開されていたため、削除できるのは管理者のみです。編集して再審査を申請できます。';

  @override
  String get submissionPermissionDenied => '現在、このアカウントには投稿の書き込み権限がありません。管理者に投稿権限の更新を依頼してください。';

  @override
  String get publishedSubmission => '公開中';

  @override
  String get publishedSubmissionTooltip => 'この情報は公開され、すべてのユーザーが閲覧できます。';

  @override
  String get registrationSuccessful => '登録が完了しました。';

  @override
  String relativeStrengthIndex(String value) {
    return 'RSI：$value';
  }

  @override
  String get repeatOptions => '繰り返し回数';

  @override
  String get repeatOptionsEvery => '每';

  @override
  String get repeatOptionsEveryDay => '毎日';

  @override
  String get repeatOptionsEveryMonth => '每月';

  @override
  String get repeatOptionsEveryTwoMonths => '2か月ごと';

  @override
  String get repeatOptionsEveryTwoWeeks => '2週間ごと';

  @override
  String get repeatOptionsEveryWeek => '每週';

  @override
  String get repeatOptionsEveryYear => '每年';

  @override
  String get repeatOptionsOnce => '一度だけ';

  @override
  String get calendarRepeatSettings => '繰り返し設定';

  @override
  String get calendarRepeatNone => '繰り返さない';

  @override
  String get replacePhoto => '変更';

  @override
  String get requiredField => '必須項目です';

  @override
  String get restart => '再スタート';

  @override
  String get replayGameLevel => 'このレベルをやり直す';

  @override
  String get retry => '再試行';

  @override
  String get review => 'レビュー';

  @override
  String get save => '保存';

  @override
  String get scrambledWords => '並べ替える単語';

  @override
  String get scrollThisArea => 'この範囲を上下にスクロール';

  @override
  String get search => '検索';

  @override
  String get searchKeywords => 'キーワード検索（カンマ区切り）';

  @override
  String get recommendationEasySearchHint => '名前やキーワードで検索';

  @override
  String get recommendationAnyDate => '日付指定なし';

  @override
  String get recommendationClearDiscovery => 'すべてクリア';

  @override
  String get recommendationSearchAndFilters => '検索と絞り込み';

  @override
  String get recommendationViewResults => '結果を見る';

  @override
  String get recommendationCollapseFilters => '絞り込みを閉じる';

  @override
  String get adjustSearchFilters => '絞り込みを調整';

  @override
  String activeSearchFilterCount(int count) {
    return '適用中の条件：$count 件';
  }

  @override
  String get recommendationMoreFilters => '詳細フィルター';

  @override
  String get recommendationCitySearch => '都市・地域を検索';

  @override
  String get applyEventCities => '適用：すべての都市';

  @override
  String applySelectedEventCities(int count) {
    return '$count 件の都市を適用';
  }

  @override
  String get eventCitiesSelectionHint => '複数の都市を選べます。「適用」で一覧を更新します。';

  @override
  String get recommendationNoMatchingCities => '読み込んだ都市に一致する項目がありません。';

  @override
  String get recommendationUnmarkedFilterHint => '料金、会場区分、対象年齢が未記載の項目も表示されます。お出かけ前に公式サイトをご確認ください。';

  @override
  String get recommendationChooseAge => '対象年齢';

  @override
  String get recommendationAnyAge => '年齢指定なし';

  @override
  String recommendationAgeRange(int min, int max) {
    return '$min〜$max歳';
  }

  @override
  String get recommendationAgeUnmarked => '対象年齢の記載なし';

  @override
  String get recommendationPriceUnmarked => '料金の記載なし';

  @override
  String get recommendationVenueUnmarked => '屋内・屋外の記載なし';

  @override
  String get recommendationLoadedNoMatches => '読み込み済みのおすすめに一致するものがありません。さらに読み込むか、条件を変更してください。';

  @override
  String get recommendationCustomDates => '日付を選択';

  @override
  String get secondaryCategoryLabel => 'サブ分類';

  @override
  String get setAlarm => 'アラーム設定';

  @override
  String get setAlarmCompleted => '✅ アラームを設定しました';

  @override
  String get speak => '音声入力';

  @override
  String get speakingText => '音声を再生';

  @override
  String get pressToPlayAudio => '押すと音声を再生します';

  @override
  String get gameInstructions => '遊び方';

  @override
  String get gameInstructionsGeneral => '画面の案内に従って問題を完成してください。スピーカーで音声を再生できます。マイクをタップして話し始め、もう一度タップして終了します。動かせるブロックは目的の位置へドラッグし、回答後に確認または送信してください。';

  @override
  String get gameInstructionsGrammar => '正しい文法を選び、文を完成させましょう。';

  @override
  String get gameInstructionsSentence => '単語を正しい順番に並べましょう。';

  @override
  String get gameInstructionsSpeaking => '画面に表示されたフレーズを話しましょう。';

  @override
  String get gameInstructionsTranslation => '問題に合う訳を選びましょう。';

  @override
  String get gameInstructionsSocial => '状況に最も合う返答を選びましょう。';

  @override
  String get gameInstructionsWordSearch => '答えの文字を順に見つけましょう。';

  @override
  String get gameInstructionsPuzzleMap => '地図のピースを組み合わせましょう。';

  @override
  String get gameInstructionsMonomino => '矢印でキャラクターをゴールまで導きましょう。';

  @override
  String get gameInstructionsPolyomino => 'ブロックをつないで道を作りましょう。';

  @override
  String get gameInstructionsScratch => '障害物を避けて宝物にたどり着きましょう。';

  @override
  String get gameInstructionsScratchMaze => '迷路を通って宝物にたどり着きましょう。';

  @override
  String get gameInstructionsMarioTranslation => '翻訳を完成させる単語を集めましょう。';

  @override
  String get gameHelpGoal => 'レベルの目標';

  @override
  String get gameHelpControls => '操作方法';

  @override
  String get gameHelpTips => 'ヒント';

  @override
  String get gameHelpChoose => '答えを選択';

  @override
  String get gameHelpArrange => '単語をドラッグして並べ替える';

  @override
  String get gameHelpLetters => '文字を順番にタップ';

  @override
  String get gameHelpDifficulty => '難易度を選択';

  @override
  String get gameHelpDrag => 'ピースを所定の位置にドラッグ';

  @override
  String get gameHelpRotate => 'ブロックをタップして回転';

  @override
  String get gameHelpBlocks => '命令ブロックをつなぐ';

  @override
  String get gameHelpRead => 'スピーカーや読み上げ対応のテキストをタップします。';

  @override
  String get gameHelpReadOnDevice => '読み上げボタンから端末で音声を再生できます。';

  @override
  String get gameHelpNoDeviceVoice => 'この端末には対応する音声がありません。オンライン音声には切り替わりません。';

  @override
  String get gameHelpResetBoard => 'やり直しボタンで盤面をリセットできます。';

  @override
  String get gameHelpRerunBlocks => 'もう一度「試しに実行」を押すと、命令を最初から実行します。';

  @override
  String get gameHelpMazeStep => '方向ブロック1個で1マス進みます。ブロックをつなぐか、繰り返しブロックでさらに進めます。';

  @override
  String get gameHelpReplayAfterRound => '結果画面から同じレベルをもう一度プレイできます。';

  @override
  String get checkOption => 'チェック';

  @override
  String get startSpeaking => 'タップして話す';

  @override
  String get finishSpeaking => 'タップして終了';

  @override
  String get answerBeforeCheck => '回答後に確認';

  @override
  String get selectAnswer => '回答を選択';

  @override
  String get dragItem => 'ドラッグ';

  @override
  String get submitAnswer => '送信';

  @override
  String get difficulty => '難易度';

  @override
  String get moveLeft => '左へ移動';

  @override
  String get moveRight => '右へ移動';

  @override
  String get jump => 'ジャンプ';

  @override
  String get shoot => '発射';

  @override
  String get speakingTitle => 'スピーキング';

  @override
  String get speakUp => '話してください';

  @override
  String get sponsor => '主催者';

  @override
  String get startDate => '開始日';

  @override
  String startsInDays(int count) {
    return '$count日後に開始';
  }

  @override
  String get startsToday => '今日開始';

  @override
  String get startsTomorrow => '明日開始';

  @override
  String get startTime => '開始時間';

  @override
  String get statusNotStarted => '未開始';

  @override
  String get subUrl => 'リンク';

  @override
  String get switchToList => 'リストに切り替え';

  @override
  String get toBeDetermined => '未定';

  @override
  String get today => '今日';

  @override
  String get todayLifeOverview => '今日の生活サマリー';

  @override
  String get toggleView => '表示切り替え';

  @override
  String get tooManyRequests => '操作が多すぎます。しばらくしてからもう一度お試しください。';

  @override
  String get totalAmount => '合計金額';

  @override
  String get twoOptionsRequired => '回答選択肢を2つ以上入力してください';

  @override
  String get unableToLoadDocument => 'このドキュメントを読み込めません。';

  @override
  String get unknownError => '不明なエラーです';

  @override
  String get unpublishedSubmission => '未公開';

  @override
  String get unsavedChangesPrompt => '変更が保存されていません。破棄しますか？';

  @override
  String get eventDraftLeaveTitle => '変更が保存されていません';

  @override
  String get eventDraftLeaveHint => '破棄されるのは今回の下書きだけです。元の記録は変更されません。';

  @override
  String get eventDraftKeepEditing => '編集を続ける';

  @override
  String get eventDraftDiscard => '変更を破棄';

  @override
  String get uploadExcel => 'Csv にアップロード';

  @override
  String get uploadFailed => '❌ アップロードに失敗しました';

  @override
  String get uploadInProgress => '❌ 前回のファイルのアップロードはまだ進行中です。';

  @override
  String get uploadSuccess => '✅ アップロード成功';

  @override
  String get url => 'URL';

  @override
  String get weekDayFri => '金';

  @override
  String get weekDayMon => '月';

  @override
  String get weekDaySat => '土';

  @override
  String get weekDaySun => '日';

  @override
  String get weekDayThu => '木';

  @override
  String get weekDayTue => '火';

  @override
  String get weekDayWed => '水';

  @override
  String get wordSearchTitle => '単語検索';

  @override
  String get year => '年';

  @override
  String get accountSecurity => 'アカウント保護';

  @override
  String get adminPasswordHelpBody => 'Life Pilot にログインできません。パスワード変更の対応をお願いします。\n\n対応後、このメールアドレスに結果をご返信ください。';

  @override
  String adminPasswordHelpEmailUnavailable(String email) {
    return 'メールアプリを開けません。$email にメールしてください。';
  }

  @override
  String get adminPasswordHelpOpened => 'メールアプリを開きました。内容を確認して送信してください。';

  @override
  String get adminPasswordHelpSubject => 'Life Pilot パスワード変更依頼';

  @override
  String get adminPasswordResetDescription => '依頼者のアカウントメールを入力して一時パスワードを作成します。ユーザーに返信し、ログイン後すぐに変更するよう案内してください。';

  @override
  String get adminPasswordResetFailed => '一時パスワードを作成できませんでした。後でもう一度お試しください。';

  @override
  String get adminPasswordResetSend => '一時パスワードを作成';

  @override
  String get adminPasswordResetTitle => 'ユーザーのパスワード再設定を支援';

  @override
  String get adminPasswordResetUserEmail => 'ユーザーのメール';

  @override
  String get adminPasswordResetUserNotFound => 'このメールのユーザーが見つかりません。';

  @override
  String get adminAccountCreateAccountType => 'アカウントの種類';

  @override
  String get adminAccountCreateAction => '承認して作成';

  @override
  String get adminAccountCreateAlreadyExists => 'このメールアドレスには既にアカウントがあります。パスワード再設定を使用してください。';

  @override
  String get adminAccountCreateFailed => 'アカウントを作成できませんでした。後でもう一度お試しください。';

  @override
  String adminAccountCreateSuccessful(String email) {
    return '$email を作成しました。仮パスワードを安全な方法で利用者へ返信してください。';
  }

  @override
  String get personalAccountTitle => '一般利用者アカウント';

  @override
  String get registrationAdminApprovalTitle => 'アカウント作成を申請';

  @override
  String get registrationAdminApprovalDescription => '登録時のパスワード入力は不要です。メールアドレスを入力し、申請を送信してください。承認後にアカウントが作成されると、管理者から仮パスワードが届きます。';

  @override
  String get registrationAdminApprovalAction => '管理者へメール';

  @override
  String get registrationAdminApprovalSubject => 'Life Pilot アカウント作成申請';

  @override
  String registrationAdminApprovalBody(String accountType) {
    return 'アカウント種類：$accountType\n\n現在のプライバシーポリシーと利用規約を読み、同意しました。申請を審査してアカウントを作成し、このメールアドレスに結果をご返信ください。';
  }

  @override
  String get registrationAdminApprovalOpened => 'メールの下書きを開きました。内容を確認して送信してください。アカウントはまだ作成されていません。管理者の承認をお待ちください。';

  @override
  String get adminTemporaryPasswordCopied => '一時パスワードをコピーしました。';

  @override
  String get adminTemporaryPasswordCopy => '一時パスワードをコピー';

  @override
  String adminTemporaryPasswordCreated(String email) {
    return '$email の一時パスワードを作成しました。';
  }

  @override
  String get adminTemporaryPasswordInstruction => 'コピーしてユーザーに返信し、ログイン後すぐに「アカウント保護」で変更するよう案内してください。';

  @override
  String get adminTemporaryPasswordLabel => '一時パスワード';

  @override
  String get changePassword => 'パスワード変更';

  @override
  String get changePasswordFailed => 'パスワードを変更できませんでした。もう一度お試しください。';

  @override
  String get changePasswordSuccessful => 'パスワードを変更しました。';

  @override
  String get confirmPassword => 'パスワードを確認';

  @override
  String get currentPassword => '現在のパスワード';

  @override
  String get currentPasswordIncorrect => '現在のパスワードが正しくありません。';

  @override
  String get hidePassword => 'パスワードを非表示';

  @override
  String get login => '  ログイン  ';

  @override
  String get loginAnonymously => 'ゲストログイン';

  @override
  String get loginError => 'ログイン失敗、もう一度お試しください。';

  @override
  String get loginRelated => 'loginRelated';

  @override
  String get logout => 'ログアウト';

  @override
  String get logoutConfirmation => '現在のアカウントからログアウトしますか？';

  @override
  String get logoutError => 'ログアウト失敗、もう一度お試しください。';

  @override
  String get moduleAuthorization => '機能権限';

  @override
  String get moduleAuthorizationDescription => '一般ユーザーに追加で許可する機能を設定します。ホームと機能メニューに同時に反映されます。';

  @override
  String get moduleAuthorizationLoadFailed => '機能権限を読み込めません。アカウントを確認して再試行してください。';

  @override
  String get moduleAuthorizationNoAccess => '追加機能は許可されていません。';

  @override
  String get moduleAuthorizationNotDeployed => '機能権限が未導入です。先に Supabase で権限 SQL を実行してください。';

  @override
  String get moduleAuthorizationSaved => '機能権限を更新しました。';

  @override
  String get moduleAuthorizationSaveFailed => '機能権限が正しく更新されませんでした。再検索してお試しください。';

  @override
  String get moduleAuthorizationSearchFirst => '先にユーザーのメールアドレスを入力して検索してください。';

  @override
  String get moduleAuthorizationUserNotFound => 'このメールアドレスのユーザーが見つかりません。';

  @override
  String get newPassword => '新しいパスワード';

  @override
  String get noPasswordError => 'パスワードを入力してください';

  @override
  String get noRecoverySession => 'システムは有効な「検証用資格情報」を見つけられないか、その資格情報の有効期限が切れています';

  @override
  String get password => 'パスワード';

  @override
  String get passwordDoesNotMeetPolicy => '新しいパスワードがセキュリティ要件を満たしていません。英字、数字、記号を追加してもう一度お試しください。';

  @override
  String get passwordHelpDescription => 'パスワードを忘れた場合は管理者にメールしてください。処理後、管理者が返信します。';

  @override
  String get passwordHelpTitle => '管理者によるサポート';

  @override
  String get passwordMismatch => 'パスワードが一致しません。';

  @override
  String get passwordMustBeDifferent => '新しいパスワードは現在のパスワードと異なるものにしてください。';

  @override
  String get passwordReauthenticationRequired => 'セキュリティ保護のため、先にメール認証でパスワードを再設定してください。';

  @override
  String get passwordRecoveryChoiceDescription => '確認メールで自分で再設定するか、管理者にメールで依頼してください。';

  @override
  String get passwordRecoveryChoiceTitle => '再設定方法を選択';

  @override
  String get passwordUpdateSuccessful => 'パスワードを更新しました。新しいパスワードでログインしてください。';

  @override
  String get register => '  登録  ';

  @override
  String get registerError => '登録に失敗しました。もう一度お試しください。';

  @override
  String get registrationVerificationRequired => '登録が完了しました。メール認証後にログインしてください。';

  @override
  String get resetByEmailVerification => '確認メールで再設定';

  @override
  String get resetByEmailVerificationDescription => '新しいパスワードを設定するための安全なリンクをメールで送信します。';

  @override
  String get resetPassword => 'パスワード再設定';

  @override
  String resetPasswordCooldown(int seconds) {
    return '$seconds秒後に再送信できます';
  }

  @override
  String get resetPasswordEmail => 'パスワード再設定メールを送信しました。メールを確認してください。';

  @override
  String get resetPasswordEmailNotFound => '登録されていないメールアドレスです';

  @override
  String get resetPasswordError => 'パスワードのリセットに失敗しました。もう一度お試しください。';

  @override
  String get showPassword => 'パスワードを表示';

  @override
  String get updatePassword => 'パスワード更新';

  @override
  String get weakPassword => 'パスワードは8文字以上で入力してください。';

  @override
  String get wrongUserPassword => 'メールかパスワードが正しくありません';

  @override
  String get dashboardLoadFailed => '情報を読み込めませんでした。しばらくしてからもう一度お試しください';

  @override
  String get dashboardUpdatingCard => '更新中…';

  @override
  String get dashboardShowingPrevious => '更新できなかったため、前回のデータを表示しています。';

  @override
  String get dashboardSettingSaveFailed => '設定を保存できませんでした。しばらくしてからもう一度お試しください';

  @override
  String get dashboardAccountInUse => '使用中';

  @override
  String get dashboardAccountClearSelection => '既定のアカウントを解除';

  @override
  String get dashboardAccountClearHint => 'ホームの選択だけを解除します。アカウントや明細は削除されません。';

  @override
  String get dashboardAccountOneEntry => '今回の記録にのみ使用';

  @override
  String get home => 'ホーム';

  @override
  String get homeInsightDiscover => '今日の予定はまだありません。気になるイベントやスポットから始めましょう。';

  @override
  String get homeInsightReadyForReview => '今日の予定は思い出・収支・ポイントと連携され、まとめて振り返れます。';

  @override
  String homeInsightResolveConflicts(int count) {
    return '今日・明日の予定が$count件重複しています。先に調整することをおすすめします。';
  }

  @override
  String homeInsightReviewOverdue(int count) {
    return '今日終了した予定のうち$count件が未確認です。大切な用事を確認しましょう。';
  }

  @override
  String get homeJourneyReviewHint => '予定の完了時に、以下の項目もまとめて記録できます。';

  @override
  String get language => '言語';

  @override
  String get languageChinese => '中国語';

  @override
  String get languageEnglish => '英語';

  @override
  String get languageJapanese => '日本語';

  @override
  String get languageKorean => '韓国語';

  @override
  String get pageRelated => 'pageRelated';

  @override
  String get pageSelectorTooltip => '機能メニュー';

  @override
  String get settings => '設定';

  @override
  String get userMenuButton => 'ユーザー選択';

  @override
  String get accountDeletionCloudOnly => 'アカウント削除の申請はクラウドモードでのみ利用できます。先に保存先をクラウドに切り替えてください。';

  @override
  String get adminPricingAccountingQuota => '家計簿明細';

  @override
  String get adminPricingAnswerDays => '解答履歴の日数';

  @override
  String get adminPricingCalendarQuota => '予定件数';

  @override
  String get adminPricingCreate => '版を作成';

  @override
  String get adminPricingCreated => '新しい料金版を作成しました。既存の特典は変わりません';

  @override
  String adminPricingCreateFailed(String error) {
    return '料金版を保存できません：$error';
  }

  @override
  String adminPricingDeleteConfirmation(String name) {
    return '$name を削除しますか？どの契約や権利にも使用されていない場合のみ削除できます。';
  }

  @override
  String get adminPricingDeleted => '料金バージョンを削除しました。';

  @override
  String get adminPricingDeleteInUse => '使用済みのバージョンは変更・削除できません。新しいバージョンを作成してください。';

  @override
  String get adminPricingPriceRule => '無料プランは0、有料プランは0より大きい料金を設定してください。';

  @override
  String get adminPricingDeleteTitle => '料金バージョンを削除';

  @override
  String get adminPricingEffectiveDate => '適用日';

  @override
  String get adminPricingGameQuota => '自作問題';

  @override
  String get adminPricingImageQuota => '画像容量（MB）';

  @override
  String get adminPricingLocalZeroUnlimited => '端末の基本記録と問題数は0で無制限です。クラウド投稿の上限は別途設定します。';

  @override
  String get adminPricingMemoryQuota => '思い出';

  @override
  String get adminPricingPointQuota => 'ポイント明細';

  @override
  String get adminPricingQuarterlyPrice => '四半期料金（TWD）';

  @override
  String get adminPricingRequired => '版名とすべての数値を入力してください';

  @override
  String get adminPricingShareQuota => '共有人数';

  @override
  String get adminPricingSubtitle => '今後の支払いと追加購入にのみ適用';

  @override
  String get adminPricingTitle => 'ユーザー料金版を作成';

  @override
  String get adminPricingUpdate => 'バージョンを更新';

  @override
  String get adminPricingUpdated => 'ユーザー料金版を更新しました。既存の契約内容は変わりません';

  @override
  String get adminPricingVersionHint => '例：2026-Q4';

  @override
  String get adminPricingVersionName => '版名';

  @override
  String get adminSubscriptionAddQuota => '現在の特典を残して上限を追加';

  @override
  String get adminSubscriptionAddQuotaHint => '新しい上限を未期限切れの上限に加算します';

  @override
  String get adminSubscriptionCloud => 'クラウド';

  @override
  String get adminSubscriptionDeleteAll => '購読と上限設定をすべて削除';

  @override
  String adminSubscriptionDeleteConfirmation(String email) {
    return '$email の購読と上限設定を削除しますか？ユーザーデータは削除されません。';
  }

  @override
  String get adminSubscriptionDeleted => '購読と上限設定を削除しました。';

  @override
  String adminSubscriptionDeleteEntitlementConfirmation(String version) {
    return 'この $version 上限だけを削除しますか？他の上限とユーザーデータは保持されます。';
  }

  @override
  String get adminSubscriptionDeleteTitle => '購読設定を削除';

  @override
  String get adminSubscriptionEmail => 'ユーザーEmail';

  @override
  String get adminSubscriptionEmailOrAllHint => 'メールを入力して個別検索。空欄で検索すると全員を表示します。';

  @override
  String get adminSubscriptionAllUsers => '全ユーザーの契約と合計容量';

  @override
  String adminSubscriptionActiveCount(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '有効な上限 $countString 件';
  }

  @override
  String get adminSubscriptionEntitlementDeleted => 'この上限を削除しました。他の上限は保持されています。';

  @override
  String get adminSubscriptionEntitlements => '作成済みの上限';

  @override
  String get adminSubscriptionExpiry => '特典期限';

  @override
  String get adminSubscriptionExpiryMustBeFuture => '終了日は現在より後にしてください。同日終了の場合は明日以降を選択してください。';

  @override
  String get adminSubscriptionSimilarQuotaTitle => '有効な上限があります';

  @override
  String get adminSubscriptionSimilarQuotaMessage => 'このユーザーには有効な上限があります。それでも追加しますか？';

  @override
  String get adminSubscriptionAddQuotaConfirm => '追加する';

  @override
  String get adminSubscriptionExtend => '延長';

  @override
  String get adminSubscriptionExtend90Days => '90日延長';

  @override
  String get adminSubscriptionExtended => '購読期間を90日延長しました。';

  @override
  String adminSubscriptionExtendedDays(int days) {
    return 'サブスクリプションを$days日延長しました。';
  }

  @override
  String get adminSubscriptionExtensionDays => '延長日数';

  @override
  String get adminSubscriptionFree => '無料';

  @override
  String get adminSubscriptionInactiveWarning => '3か月間変更がない場合、アカウントとクラウドデータを削除します。';

  @override
  String get adminSubscriptionInvalidExtensionDays => '1～3650日の範囲で入力してください。';

  @override
  String get adminSubscriptionLoadedForEditing => '現在の購読を読み込みました。編集して保存できます。';

  @override
  String get adminSubscriptionLocal => '本体無制限';

  @override
  String get adminSubscriptionLookupRequired => '先にデータを検索してください。';

  @override
  String get adminSubscriptionMultiplier => '上限倍率';

  @override
  String get adminSubscriptionNoExpiry => '無料版に期限はありません';

  @override
  String get adminSubscriptionNoPricing => '先に料金版を作成してください';

  @override
  String get adminSubscriptionNote => '補足';

  @override
  String get adminSubscriptionNotFound => '購読データが見つかりません';

  @override
  String get adminSubscriptionNotFoundCreate => 'このユーザーの新しい購読を作成できます。';

  @override
  String get adminSubscriptionPaid => '有料';

  @override
  String get adminSubscriptionPlan => 'プラン';

  @override
  String get adminSubscriptionPricingVersion => '料金版';

  @override
  String get adminSubscriptionSave => '購読を保存';

  @override
  String get adminSubscriptionSaved => '購読設定を保存しました';

  @override
  String adminSubscriptionSaveFailed(String error) {
    return '保存失敗：$error';
  }

  @override
  String get adminSubscriptionStoragePlan => '保存プラン';

  @override
  String get adminSubscriptionSubtitle => '購入時の料金と上限を適用';

  @override
  String adminSubscriptionTimes(int count) {
    return '$count倍';
  }

  @override
  String get adminSubscriptionTitle => '購読管理';

  @override
  String get adminSubscriptionUserNotFound => 'ユーザーアカウントが見つかりません';

  @override
  String get adminVendorPricingCreated => '主催者料金バージョンを作成しました。';

  @override
  String get adminVendorPricingSubtitle => '今後の購入は最新の有効バージョンを使用し、既存の権利は購入時の内容を保持します。';

  @override
  String get adminVendorPricingTitle => 'ベンダー料金バージョンを作成';

  @override
  String get adminVendorPricingUpdated => '主催者料金バージョンを更新しました。';

  @override
  String get adminVendorSubscriptionSaved => '主催者サブスクリプションを保存しました。';

  @override
  String get adminVendorSubscriptionSubtitle => '料金バージョン、利用枠倍率、有効期限を指定します。';

  @override
  String get adminVendorSubscriptionTitle => '主催者サブスクリプション管理';

  @override
  String get calendarInvitationQuotaExceeded => 'カレンダー共有の上限に達しました。既存の共有を削除するか、プランを変更してください。';

  @override
  String get dataCleanupCloudExplanation => 'クラウドの超過状況を確認し、超過分のみ、または全データを削除できます。';

  @override
  String get dataStorageCloud => 'クラウド';

  @override
  String get dataStorageCloudWarning => 'クラウドデータは複数端末で利用でき、プランの上限が適用されます。';

  @override
  String get dataStorageLocal => 'このデバイス';

  @override
  String get localAccessRequired => 'このアカウントでは端末への保存が有効になっていません。';

  @override
  String get calendarHolidaysUnavailable => '一部の祝日情報を取得できませんでした。';

  @override
  String get calendarLoadingEvents => '今月の予定を読み込んでいます…';

  @override
  String calendarDayReading(String date) {
    return '$dateの予定を読み込んでいます…';
  }

  @override
  String calendarDayReadFailed(String date) {
    return '$dateの予定を読み込めませんでした。';
  }

  @override
  String get calendarRefreshingEvents => '今月の予定を更新しています…';

  @override
  String get calendarShowingPreviousEvents => '更新できなかったため、前回読み込んだ予定を表示しています。';

  @override
  String get dataStorageLocalWarning => 'ローカルデータは、このデバイス、ブラウザ、現在のブラウザプロファイルでのみ表示できます。別のデバイス、ブラウザ、プロファイルには自動表示されません。アプリの削除やサイト／ブラウザデータの消去で永久に失われる可能性があります。プラン上限内であればクラウドへ戻せます。';

  @override
  String get storageSettingsCurrentLocation => '現在の保存先';

  @override
  String get storageSettingsTransfer => 'データの移行';

  @override
  String get storageSettingsReconnectToTransfer => '移行には接続が必要です。オンラインで再ログインしてください。';

  @override
  String get storageSettingsTransferDescription => '移行するとデータの保存先が変わります。実行前に確認画面が表示されます。';

  @override
  String get storageSettingsExportDescription => 'コピーをエクスポートします。元のデータは移動も削除もされません。';

  @override
  String get storageExportScope => 'エクスポート対象';

  @override
  String get dataExportCalendar => 'カレンダー';

  @override
  String get dataExportAccounting => '家計簿の口座と明細';

  @override
  String get dataExportPoints => 'ポイントの口座と明細';

  @override
  String get storageExportEmpty => 'この範囲にエクスポートできるデータはありません。';

  @override
  String get storageExportWorking => 'エクスポート中…';

  @override
  String get storageSettingsDeviceExportOnly => 'この画面では、この端末に保存されたデータのみエクスポートできます。';

  @override
  String get storageSettingsCleanupDescription => 'クリーンアップではデータが削除されます。確定する前に対象を確認してください。';

  @override
  String get dataStorageTitle => '保存先';

  @override
  String dataUploadQuotaExceeded(String resource, int used, int incoming, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat incomingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String incomingString = incomingNumberFormat.format(incoming);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return 'アップロードをキャンセルしました：$resource はクラウドで $usedString 件使用中です。今回 $incomingString 件を追加すると、プラン上限 $quotaString 件を超えます。';
  }

  @override
  String get dataUploadToCloud => 'ローカルデータをクラウドへアップロード（管理者）';

  @override
  String get dataUploadToCloudAction => 'ローカルデータをクラウドへ移動';

  @override
  String get dataUploadToCloudConfirm => 'クラウドと競合しないデータのみアップロードします。失敗したデータはこの端末に残ります。続行しますか？';

  @override
  String get dataUploadToCloudFailed => '一部のデータをアップロードできなかったため、この端末に保持しました。';

  @override
  String get dataUploadToCloudSuccess => 'ローカルデータをクラウドへアップロードしました。';

  @override
  String get quotaFreePeriodActive => '現在有効';

  @override
  String get quotaFreePeriodAutomaticHint => '設定した開始日時から終了日時までのみ容量制限を停止します。';

  @override
  String get quotaFreePeriodClear => '設定を削除';

  @override
  String get quotaFreePeriodClearConfirm => '容量無制限期間を削除しますか？通常のプラン上限が直ちに適用されます。';

  @override
  String get quotaFreePeriodCleared => '容量無制限キャンペーンを削除しました。';

  @override
  String get quotaFreePeriodDescription => 'この期間に追加するクラウドデータはプラン上限の対象外です。終了後は自動的に通常の上限へ戻ります。';

  @override
  String get quotaFreePeriodDisabled => '無効';

  @override
  String get quotaFreePeriodEdit => '期間を編集';

  @override
  String get quotaFreePeriodEmpty => '容量無制限期間は設定されていません。';

  @override
  String get quotaFreePeriodEnabled => 'この期間を有効にする';

  @override
  String get quotaFreePeriodEnd => '終了日時';

  @override
  String get quotaFreePeriodEnded => '終了済み';

  @override
  String get quotaFreePeriodInvalidRange => '終了日時は開始日時より後にしてください。';

  @override
  String get quotaFreePeriodName => 'キャンペーン名';

  @override
  String get quotaFreePeriodNew => '期間を作成';

  @override
  String get quotaFreePeriodSaved => '容量無制限キャンペーンを保存しました。';

  @override
  String get quotaFreePeriodSaveFailed => '容量無制限キャンペーンを保存できませんでした。';

  @override
  String get quotaFreePeriodScheduled => '開始予定';

  @override
  String get quotaFreePeriodStart => '開始日時';

  @override
  String get quotaFreePeriodTitle => '容量無制限キャンペーン';

  @override
  String get quotaFreePeriodTargetAccounts => '対象アカウント';

  @override
  String get quotaFreePeriodTargetAccountsHint => '複数のメールをカンマまたは改行で区切って入力します。空欄の場合はすべての一般ユーザーが対象です。';

  @override
  String get quotaFreePeriodAllUsers => 'すべての一般ユーザーが対象';

  @override
  String quotaFreePeriodSelectedUsers(int count) {
    return '指定した $count アカウントのみ';
  }

  @override
  String get quotaFreePeriodUserBanner => 'キャンペーン期間中は新規データが無制限で、クラウドとこの端末を自由に切り替えられます。終了後は通常のプラン上限に戻ります。';

  @override
  String get quotaFreePeriodUserBannerShort => 'キャンペーン期間中は新規データが無制限です。';

  @override
  String get quotaFreePeriodDetailsHint => '詳細を見る';

  @override
  String quotaFreePeriodEndsOn(String date) {
    return 'キャンペーンは $date に終了します。';
  }

  @override
  String get quotaFreePeriodEndingToday => 'キャンペーンは本日終了します。';

  @override
  String quotaFreePeriodEndingInDays(int days) {
    return 'キャンペーンは $days 日後に終了します。';
  }

  @override
  String get quotaFreePeriodReminderDays => '終了前の通知日数（任意）';

  @override
  String get quotaFreePeriodReminderDaysHint => '空欄の場合、最終日まで通常のキャンペーン案内のみ表示します。';

  @override
  String get quotaFreePeriodReminderDaysInvalid => '通知日数は 1～365 を入力するか、空欄にしてください。';

  @override
  String quotaFreePeriodReminderSummary(int days) {
    return '終了 $days 日前から利用者へ通知';
  }

  @override
  String get quotaFreePeriodUnnamed => '名称未設定キャンペーン';

  @override
  String get recordCategoryAllowance => '手当';

  @override
  String get subscriptionActualQuotaTitle => '現在のバージョンと利用量';

  @override
  String subscriptionCloudVersionName(String version) {
    return 'クラウド $version';
  }

  @override
  String get subscriptionCommonFeatures => '両プランに含まれる機能';

  @override
  String get subscriptionCommonFeaturesDetail => 'カレンダー、家計簿、ポイント、おすすめイベント・スポット、管理者問題集。本体保存データは無制限です。株式とビジネスプランは管理者専用です。';

  @override
  String get subscriptionCurrentAdmin => '現在の権限：管理者（無制限）';

  @override
  String get subscriptionCurrentCloudPlus => '現在：クラウド Plus';

  @override
  String get subscriptionCurrentFree => '現在のプラン：クラウド無料';

  @override
  String get subscriptionCurrentLocalPlus => '現在：ローカル Plus';

  @override
  String get subscriptionDeleteRecordHint => '削除すると今日の小計と合計も再計算されます。';

  @override
  String subscriptionDowngradeWarning(String date) {
    return 'クラウドデータが無料枠を超えています。$date までに超過分を移動または削除してください。';
  }

  @override
  String subscriptionExpiringSoon(int days) {
    return 'サブスクリプションは $days 日以内に終了します';
  }

  @override
  String subscriptionPartialExpiringSoon(int days) {
    return '一部のサブスクリプションは $days 日以内に終了します';
  }

  @override
  String get subscriptionPartialExpiryImpact => '他のサブスクリプションは引き続き有効です。終了後の合計利用枠は以下のとおりです。';

  @override
  String get subscriptionExpiringCloudImpact => '終了後は残りの有効なクラウド枠を適用し、有料枠がなければ無料枠に切り替わります。超過データは猶予期間後に整理対象となります。';

  @override
  String get subscriptionExpiringLocalImpact => '更新しなくても、適用される端末無料プランがあれば追加・編集できます。それ以外は、端末データの閲覧と削除のみ可能です。';

  @override
  String get subscriptionLocalNoCalendarSharing => 'カレンダー共有はクラウド保存モードでのみ利用できます。';

  @override
  String get subscriptionQuotaScheduleTitle => '期限後の容量変化';

  @override
  String subscriptionQuotaAfterExpiry(String date) {
    return '$date 終了後の利用可能枠';
  }

  @override
  String get subscriptionEffectiveDate => '適用開始日';

  @override
  String get subscriptionFreeName => 'クラウド無料プラン';

  @override
  String get subscriptionFreePrice => 'NT\$0';

  @override
  String get subscriptionImagePlusOnly => '画像のアップロードはPlusで利用できます。';

  @override
  String get subscriptionImageStorage => '画像容量';

  @override
  String get subscriptionInactiveAccountWarning => '無料アカウントに有効期限はありません。3か月間データの追加・変更がない場合、アカウントとクラウドデータは自動的に削除されます。';

  @override
  String get subscriptionLatestLocalVersionTitle => '次回の支払いに適用されるローカル Plus 版';

  @override
  String get subscriptionLocalAnswerHistory => 'この端末の回答履歴は件数制限なし';

  @override
  String get subscriptionLocalPaidFeature => '契約期間中、この端末の記録と画像は数量制限なし。他の端末には自動表示されません';

  @override
  String get subscriptionCloudSubmissionUsage => 'クラウド投稿の利用状況';

  @override
  String get subscriptionLocalPaidName => 'デバイス Plus';

  @override
  String subscriptionLocalUsage(int used) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);

    return 'この端末：$usedString 件／制限なし';
  }

  @override
  String subscriptionLocalVersionName(String version) {
    return 'デバイス $version';
  }

  @override
  String subscriptionNextCloudVersionName(String version) {
    return '次回支払い：クラウド $version';
  }

  @override
  String get subscriptionNextCloudVersionTitle => '次回の支払いに適用されるクラウド版';

  @override
  String subscriptionNextLocalVersionName(String version) {
    return '次回支払い：デバイス $version';
  }

  @override
  String get subscriptionNextVersionTitle => '次回支払いに適用される最新版';

  @override
  String subscriptionOverageItem(String resource, int used, int quota, int excess) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat excessNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String excessString = excessNumberFormat.format(excess);

    return '$resource：$usedString/$quotaString（$excessString 件超過）';
  }

  @override
  String get subscriptionPlansTitle => 'プランとサブスクリプション';

  @override
  String get subscriptionPlusName => 'クラウド Plus';

  @override
  String get subscriptionPlusPersonalRecords => 'カレンダー、家計簿、ポイント、思い出のクラウドデータ各300件';

  @override
  String get subscriptionPlusPrice => '四半期 NT\$129から';

  @override
  String get subscriptionPricingVersion => '現在のバージョン';

  @override
  String get subscriptionPurchaseComingSoon => 'アプリ内サブスクリプションは近日公開';

  @override
  String get subscriptionPurchaseExplanation => '現在Plusは購入できません。ストア決済開始後、このページに正式価格、更新条件、購入、購入の復元、サブスクリプション管理を表示します。';

  @override
  String get subscriptionQuarterlyPayment => '四半期料金';

  @override
  String get subscriptionQuotaMultiplier => '容量倍率';

  @override
  String get subscriptionQuotaReached => '現在のプランの上限に達しました。古いデータを削除してから追加するか、Plusへアップグレードしてください。';

  @override
  String subscriptionQuotaReachedDetail(int used, int quota, int remaining) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat remainingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String remainingString = remainingNumberFormat.format(remaining);

    return 'クラウド上限に達しました。$quotaString 件中 $usedString 件を使用中で、あと $remainingString 件追加できます。古いデータを削除するか、このデバイスへ切り替えるか、Plusへアップグレードしてください。';
  }

  @override
  String get subscriptionRenewalRequired => '変更が拒否されました。利用枠を再読み込みし、解決しない場合は管理者に連絡してください。';

  @override
  String subscriptionUsage(int used, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return '使用済み $usedString／$quotaString';
  }

  @override
  String subscriptionValidUntil(String date) {
    return '有効期限：$date';
  }

  @override
  String subscriptionVersionOffer(String version, String date, int price) {
    return '$version・$date適用・四半期NT\$$price';
  }

  @override
  String get vendorContentQuotaReached => '公開枠が上限に達しました。公開中の情報を削除するか、主催者プランをアップグレードしてください。';

  @override
  String get vendorImageQuotaReached => '画像容量が上限に達しました。画像を削除するか、主催者プランをアップグレードしてください。';

  @override
  String vendorPlanActivityQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '期限前のイベント投稿は最大 $countString 件';
  }

  @override
  String vendorPlanAttractionQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '期限前のスポット投稿は最大 $countString 件';
  }

  @override
  String vendorPlanImageQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '画像容量 $countString MB';
  }

  @override
  String get vendorPricingActiveOnlyNote => '利用枠は終了していない情報のみ数えます。終了済みの情報は公開枠を使用しません。';

  @override
  String get vendorPricingDescription => '無料で始め、必要に応じて公開件数と分析期間を拡張できます。';

  @override
  String get vendorPricingTitle => '主催者向けプラン';

  @override
  String get vendorQuotaFullHint => '上限に達しました。アップグレードするか、有効な投稿を削除してください。';

  @override
  String get vendorQuotaNearFullHint => '上限が近づいています。次の投稿前にプランをご確認ください。';

  @override
  String vendorQuotaRemaining(int count, String suffix) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '残り $countString$suffix';
  }

  @override
  String get weatherClouds => 'くもり';

  @override
  String get addToSchedule => '旅程に追加する';

  @override
  String get addToCalendarHint => 'カレンダーに追加';

  @override
  String get addToMemoryHint => '思い出に追加';

  @override
  String get copyContent => '内容をコピー';

  @override
  String get copyContentHint => '元のデータを変更せず、独立したデータとして作成します。';

  @override
  String get copyToPage => 'コピー先';

  @override
  String get copyCalendarDestinationHint => 'カレンダーに新しい予定を作成します。';

  @override
  String get copyMemoryDestinationHint => '新しい思い出として保存します。';

  @override
  String get copyRefreshPending => '画面を更新できませんでした。';

  @override
  String get addSchedule => '予定を追加';

  @override
  String get calendarCancelAllShares => 'すべての共有を停止';

  @override
  String get calendarCancelSingleShare => 'この予定の共有を停止';

  @override
  String get calendarInvitationAccept => '承認';

  @override
  String get calendarInvitationAccepted => '承認済み';

  @override
  String get calendarInvitationAccountNotFound => 'アカウントが見つかりません。';

  @override
  String get calendarInvitationDecline => '拒否';

  @override
  String get calendarInvitationDeclined => '拒否済み';

  @override
  String get calendarInvitationDuplicate => 'これらの予定はすでにこのアカウントと共有されています。';

  @override
  String get calendarInvitationEventUnavailable => '選択した予定が存在しないか共有できません。更新して選び直してください。';

  @override
  String get calendarInvitationFailed => 'カレンダーの招待を更新できませんでした。';

  @override
  String calendarInvitationFailedWithReason(String reason) {
    return 'カレンダーの招待を更新できませんでした：$reason';
  }

  @override
  String get calendarInvitationPending => '承認待ち';

  @override
  String get calendarInvitationRevoked => '共有停止';

  @override
  String get calendarInvitationSelfInvite => '自分のアカウントを招待することはできません。';

  @override
  String get calendarInvitationSent => '招待を送信しました。';

  @override
  String get calendarInvitationStateChanged => '招待の状態が変更されました。更新してもう一度操作してください。';

  @override
  String get calendarWholeShare => 'カレンダー全体（編集・削除可）';

  @override
  String get calendarWholeShareDescription => '招待を承諾すると、相手は現在と今後の予定を閲覧、編集、削除できます。削除は元の予定にも反映されます。アクセスは取り消せます。';

  @override
  String get calendarSelectedReadOnly => '選択した予定を閲覧専用で共有します。';

  @override
  String get calendarInvite => '閲覧者を招待';

  @override
  String get calendarSendShare => '共有を送信';

  @override
  String get calendarInviteHint => 'メールをカンマまたは改行で区切って入力';

  @override
  String get calendarDayEmpty => 'この日の予定はありません。';

  @override
  String get calendarNoShareableEvents => '共有できる予定はありません。';

  @override
  String get calendarNoSharedEvents => '現在共有中の予定はありません。';

  @override
  String get calendarReceivedInvitations => '受信した招待';

  @override
  String get calendarSearchEmail => 'メールアドレス';

  @override
  String get calendarSearchEvent => '予定';

  @override
  String get calendarSelectEventRequired => '共有する予定を1件以上選択してください。';

  @override
  String get calendarSentInvitations => '送信した招待';

  @override
  String get calendarShareAllEvents => 'すべての予定を共有';

  @override
  String calendarSharedBy(String account) {
    return '$account が共有';
  }

  @override
  String get calendarSharedReadOnly => '共有カレンダー・閲覧のみ';

  @override
  String get calendarShareEvents => '共有する予定を選択';

  @override
  String get calendarSharing => '共有カレンダー';

  @override
  String get calendarSharingUpdated => 'カレンダー共有を更新しました。';

  @override
  String get calendarStopReceiving => '表示を停止';

  @override
  String get pagCalendar => 'pagCalendar';

  @override
  String get reminderOptions => '通知オプション';

  @override
  String get reminderOptions15MinutesBefore => '15分前';

  @override
  String get reminderOptions30MinutesBefore => '30分前';

  @override
  String get reminderOptionsDefaultDayBefore8am => '前日の8時';

  @override
  String get reminderOptionsDefaultSameDay8am => '当日8時';

  @override
  String get reminderOptionsOneHourBefore => '1時間前';

  @override
  String get reminderOptionsOneMonthBefore => '1か月前';

  @override
  String get reminderOptionsOneWeekBefore => '1週間前';

  @override
  String get reminderOptionsTwoDaysBefore => '2日前';

  @override
  String get reminderOptionsTwoWeeksBefore => '2週間前';

  @override
  String get scheduleAlreadyStarted => '予定は開始済みです';

  @override
  String get scheduleAwaitingReview => '確認待ちの予定';

  @override
  String scheduleConflictBeforeSave(int count, String details) {
    return 'この時間は未完了の予定$count件と重複しています：\n$details\nそれでも保存しますか？';
  }

  @override
  String get calendarConflictTitle => '予定の重複';

  @override
  String get calendarConflictDraft => '今回の予定';

  @override
  String get calendarConflictExisting => '既存の予定';

  @override
  String get calendarConflictOverlap => '重複する時間';

  @override
  String get calendarConflictBackToEdit => '編集に戻る';

  @override
  String get calendarConflictSaveAnyway => 'それでも保存';

  @override
  String get calendarConflictReadFailed => '予定の重複を確認できませんでした。保存されていません。';

  @override
  String scheduleConflictCount(int count) {
    return '今日・明日に$count件の予定時間が重複しています';
  }

  @override
  String scheduleConflictToday(int count) {
    return '今日の予定に時間重複が$count件あります';
  }

  @override
  String scheduleConflictTomorrow(int count) {
    return '明日の予定に時間重複が$count件あります';
  }

  @override
  String get scheduleDuplicateConfirmation => 'この項目はすでにカレンダーにあります。もう一度追加しますか？';

  @override
  String get scheduleNeedsReview => '予定は終了しています。完了したか確認してください。';

  @override
  String scheduleNeedsReviewCount(int count) {
    return '確認待ちの予定が$count件あります';
  }

  @override
  String scheduleStartsInHours(int count) {
    return '$count時間後に開始';
  }

  @override
  String scheduleStartsInMinutes(int count) {
    return '$count分後に開始';
  }

  @override
  String get todaySchedule => '本日の予定';

  @override
  String tomorrowScheduleCount(int count) {
    return '明日の予定：$count件';
  }

  @override
  String get upcomingSchedule => '今後の予定';

  @override
  String viewRemainingSchedules(int count) {
    return '残り$count件の予定を見る';
  }

  @override
  String get attractionAddEdit => '観光地を追加／編集';

  @override
  String get completeEventMessage => '完了すると、この旅行は本日のリストから消えます。';

  @override
  String get completeEventTitle => '旅程を完成させてください';

  @override
  String get eventCompletionOnly => '予定だけを完了';

  @override
  String get eventCompletionOptional => '任意の追加記録';

  @override
  String get eventCompletionReview => '追加する記録';

  @override
  String get eventCompletionNoAccount => 'アカウントが未選択でも予定は完了できます。';

  @override
  String get eventCompletionEnterAmount => '0 より大きい値を入力してください';

  @override
  String get eventCompletionRetryReminder => 'リマインダーを再試行';

  @override
  String get eventAdd => 'イベントを追加';

  @override
  String get eventAddEdit => 'イベントの追加／編集';

  @override
  String get eventAddOk => '✅ イベントを追加しました';

  @override
  String get eventAddSub => 'サブ項目を追加';

  @override
  String get calendarSubEvents => 'サブ予定';

  @override
  String get calendarAddSubEvent => 'サブ予定を追加';

  @override
  String get calendarUntitledSubEvent => '名前のないサブ予定';

  @override
  String get calendarRemoveSubEvent => 'サブ予定を削除';

  @override
  String get eventAlreadyExists => 'このイベントは既に存在します';

  @override
  String get eventCompleted => '予定を完了しました';

  @override
  String get eventCompletionNotConfirmed => '予定の完了を確認できませんでした。再試行する前にカレンダーで確認してください。';

  @override
  String get eventCompletionAccountsChanged => 'よく使うアカウントが変更されたか、切り替え中です。選択中のアカウントを確認してから、未登録の明細を追加してください。';

  @override
  String get eventCompletionRolledBack => '予定と選択した明細は保存されませんでした。';

  @override
  String eventCompletionUnconfirmed(String items) {
    return '確認できなかった項目：$items';
  }

  @override
  String get eventCompletionCheckBeforeAdding => '再登録する前に、該当する記録があるか確認してください。';

  @override
  String get eventCompletionMemoryKept => '思い出は既に登録されているため、上書きしませんでした。';

  @override
  String get eventCompletionAlreadyDone => 'この予定はすでに完了済みです。関連する記録は追加しませんでした。';

  @override
  String get eventCompletionNotFound => '予定が見つからないため、関連する記録は追加しませんでした。';

  @override
  String get calendarCompletionReminderNotUpdated => '予定は保存しましたが、この端末のリマインダーは更新できませんでした。';

  @override
  String eventCompletedWithRecords(String items) {
    return '予定を完了しました：$items';
  }

  @override
  String get eventDelete => 'イベントを削除';

  @override
  String get eventExpense => '支出';

  @override
  String get eventIncome => '収入';

  @override
  String get eventRefresh => 'おすすめイベントを更新';

  @override
  String get eventRefreshFailed => 'おすすめイベントを更新できませんでした。後でもう一度お試しください。';

  @override
  String eventRefreshFailedSummary(int successful, int attempted, int failed) {
    return '更新未完了：$attempted件中$successful件成功、$failed件失敗しました。後でもう一度お試しください。';
  }

  @override
  String get eventRefreshRunning => 'おすすめイベントを更新しています。しばらくしてからご確認ください。';

  @override
  String get eventRefreshSucceeded => 'おすすめイベントを更新しました。';

  @override
  String eventRefreshSucceededSummary(int successful, int attempted, int failed) {
    return '更新完了：$attempted件中$successful件成功、$failed件失敗しました。';
  }

  @override
  String get eventSaved => '✅ イベントを保存しました';

  @override
  String get eventSaveError => 'イベント名は空にできません';

  @override
  String get eventSaveFailed => 'イベントを保存できませんでした。しばらくしてからもう一度お試しください';

  @override
  String eventSessionCount(int count) {
    return '全$count回';
  }

  @override
  String get editorSaved => '保存しました。';

  @override
  String get editorSavedOutsideFilter => '保存しました。現在の絞り込み条件には一致しません。';

  @override
  String get editorSavedRefreshFailed => '一覧を更新できませんでした。';

  @override
  String get calendarEditorAdvanced => '詳細設定';

  @override
  String get eventSub => 'サブイベント';

  @override
  String get findRecommendedEvent => 'イベントを探す';

  @override
  String get findRecommendedPlace => 'スポットを探す';

  @override
  String multiDayEvent(int count) {
    return '連続$count日間';
  }

  @override
  String get noEventsToUpload => '❌ アップロードするイベントはありません';

  @override
  String get pageRecommendEvent => 'pageRecommendEvent';

  @override
  String get personalEvent => '個人のイベント';

  @override
  String get recommendEvent => 'おすすめイベント';

  @override
  String get recommendEventZero => '現在おすすめイベントはありません';

  @override
  String get recommendPlaces => 'おすすめの観光地';

  @override
  String get recommendPlacesZero => '現在、おすすめのスポットはありません';

  @override
  String get vendorActiveActivities => '公開中のイベント';

  @override
  String get vendorActiveAttractions => '公開中のスポット';

  @override
  String vendorActivityAttractionMix(int activities, int attractions) {
    return '有効なイベント $activities 件・観光地 $attractions 件';
  }

  @override
  String get vendorActivityLabel => 'イベント';

  @override
  String get vendorAllActivities => 'すべての投稿';

  @override
  String get vendorAllShort => '全て';

  @override
  String get vendorAnalyticsCardClicks => 'ナビクリック';

  @override
  String get vendorAnalyticsDays => '分析日数（0＝提供なし）';

  @override
  String vendorAnalyticsDescription(int days) {
    return '直近 $days 日間のイベントとスポットへの反応です。';
  }

  @override
  String get vendorAnalyticsDislikes => '低評価';

  @override
  String get vendorAnalyticsEmpty => '公開コンテンツが閲覧・操作されると、ここに効果が表示されます。';

  @override
  String get vendorAnalyticsLikes => 'いいね';

  @override
  String get vendorAnalyticsPageViews => 'ページ閲覧';

  @override
  String get vendorAnalyticsRegistrationClicks => '申込クリック';

  @override
  String get vendorAnalyticsSaves => '保存';

  @override
  String get vendorAnalyticsTitle => '効果分析';

  @override
  String get vendorAttractionLabel => '観光地';

  @override
  String get vendorAttractionSubmissionGuideTitle => '観光地を見つけてもらう';

  @override
  String get vendorClickThroughRate => '閲覧からクリック';

  @override
  String get vendorContentMixTitle => 'コンテンツ概要';

  @override
  String get vendorCreateAccountAction => '主催者アカウントを作成';

  @override
  String get vendorRecruitmentHeadline => 'あなたのイベントを参加者のカレンダーへ';

  @override
  String get vendorRecruitmentBenefit => 'イベントを保存し、予定に追加して、主催者サイトで申し込めます。今の申込システムをそのまま使えます。';

  @override
  String get vendorRecruitmentReview => '審査への提出だけでは公開されません。審査は情報の完全性を確認するもので、素材の利用許可を与えるものではありません。';

  @override
  String get vendorRecruitmentAfterApproval => 'アカウント承認後は、ログインして投稿センターから最初のイベントを追加できます。';

  @override
  String get vendorListingExampleAction => '掲載サンプルを見る';

  @override
  String get vendorExampleActivity => '掲載例｜週末ハンドメイドマーケット';

  @override
  String get vendorExampleNotice => 'ログイン不要のサンプルです。保存、カレンダーへの追加、申込サイトへの移動は行いません。';

  @override
  String get vendorExampleSave => 'イベントを保存';

  @override
  String get vendorExampleSaveHint => '気になるイベントを後で見返せます。';

  @override
  String get vendorExampleCalendarHint => '日時を自分のカレンダーに追加できます。';

  @override
  String get vendorExampleOriginalSite => '主催者サイトで申し込む';

  @override
  String get vendorExampleOriginalSiteHint => '主催者のリンクから元のサイトで申し込めます。';

  @override
  String get vendorOpenSubmissionCenter => '投稿センターへ';

  @override
  String get vendorCreateAccountDescription => 'アカウントを作成すると、ユーザーはイベントやスポットをカレンダーに追加し、ナビを開き、保存して、掲載した外部申込リンクへ進めます。情報の更新や反応の確認もできます。';

  @override
  String get vendorCreateAccountTitle => 'イベント主催者ですか？';

  @override
  String get vendorDashboardLoadFailed => '主催者情報を読み込めませんでした。';

  @override
  String get vendorDashboardSubtitle => '投稿と審査を管理し、閲覧・保存・ナビ・外部申込リンクのクリック結果から内容を改善できます。';

  @override
  String get vendorDashboardTitle => '主催者ワークスペース';

  @override
  String get vendorManageActivities => 'イベントを管理';

  @override
  String get vendorManageAttractions => 'スポットを管理';

  @override
  String get vendorMineShort => '自分';

  @override
  String get vendorMySubmissions => '自分の投稿';

  @override
  String get vendorNextStepClickMessage => '紹介文、見どころ、画像を改善し、開きたくなる理由を伝えましょう。';

  @override
  String get vendorNextStepClickTitle => '閲覧を興味につなげる';

  @override
  String get vendorNextStepExposureMessage => '明確な名称、カバー画像、都市情報で、見つけやすく理解しやすくなります。';

  @override
  String get vendorNextStepExposureTitle => '第一印象をわかりやすく';

  @override
  String get vendorNextStepFirstMessage => '正確な日付、場所、画像、申込リンクを含むイベントから始めましょう。';

  @override
  String get vendorNextStepFirstTitle => '最初の情報を公開しましょう';

  @override
  String get vendorNextStepGrowingMessage => '日付と空き状況を更新し、転換率を次の投稿改善に活用しましょう。';

  @override
  String get vendorNextStepGrowingTitle => '情報が行動につながっています';

  @override
  String get vendorNextStepRegistrationMessage => '申込URLが有効で、申込方法と案内が明確か確認してください。';

  @override
  String get vendorNextStepRegistrationTitle => '申込をわかりやすく';

  @override
  String get vendorNextStepReviewMessage => 'ここで結果を確認できます。承認後、予定を立てるすべてのユーザーに公開されます。';

  @override
  String get vendorNextStepReviewTitle => '投稿を審査中です';

  @override
  String vendorPendingReviewCount(int count) {
    return '$count 件の投稿が審査待ちです';
  }

  @override
  String get vendorPendingReviewHint => '審査状況をここで確認できます。承認後はすべてのユーザーに公開されます。';

  @override
  String vendorPositiveActions(int count) {
    return '保存・いいね $count 件';
  }

  @override
  String vendorPublishedPendingMix(int published, int pending) {
    return '公開 $published 件・審査待ち $pending 件';
  }

  @override
  String get vendorQualityCity => '都市';

  @override
  String get vendorQualityDate => '日付';

  @override
  String get vendorQualityDescription => '説明';

  @override
  String get vendorQualityLink => '申込リンク';

  @override
  String get vendorQualityLocation => '場所';

  @override
  String get vendorQualityName => 'タイトル';

  @override
  String vendorQualityProgress(int count, int total) {
    return '投稿の完成度：$count／$total';
  }

  @override
  String vendorQuarterlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return '四半期 NT\$$priceString';
  }

  @override
  String get vendorRecentSubmissionsEmpty => '投稿はまだありません。最初のイベントまたは観光地を追加してください。';

  @override
  String get vendorRecentSubmissionsTitle => '最近の投稿';

  @override
  String get vendorRegistrationAnalytics => '閲覧・保存・ナビ・外部申込リンクのクリックを確認';

  @override
  String get vendorRegistrationDescription => '単なる掲載ではありません。ユーザーはイベントやスポットをカレンダーに追加し、ナビを開き、保存して、外部の申込ページへ進めます。';

  @override
  String get vendorRegistrationFreeStart => '無料の主催者プランから開始';

  @override
  String get vendorRegistrationRate => 'クリックから申込';

  @override
  String get vendorRegistrationTitle => '主催者アカウント';

  @override
  String get vendorSubmissionBenefitManage => '自分で情報を管理';

  @override
  String get vendorSubmissionBenefitReach => 'ユーザーの予定づくりに入る';

  @override
  String get vendorSubmissionBenefitReview => '審査状況が明確';

  @override
  String get vendorSubmissionDescription => '予定を計画しているユーザーにイベントやスポットを届け、公開後も投稿者が管理できます。';

  @override
  String get vendorSubmissionGuideDescription => '正確な日付、会場、主催者、申込URLを入力してください。審査後に公開され、修正すると再審査となります。';

  @override
  String get vendorSubmissionGuideTitle => 'イベントを見つけてもらう';

  @override
  String get vendorSubmissionTitle => '投稿センター';

  @override
  String get vendorSubmitActivity => 'イベントを投稿';

  @override
  String get vendorSubmitAttraction => '観光地を投稿';

  @override
  String get vendorSubmitShort => '投稿';

  @override
  String get vendorUntitledSubmission => '無題の投稿';

  @override
  String viewRemainingRecommendations(int count) {
    return '残り$count件のおすすめを見る';
  }

  @override
  String get weekendEvent => '週末イベント';

  @override
  String get city => '市区町村';

  @override
  String get country => '国';

  @override
  String get countryAustralia => 'オーストラリア';

  @override
  String get countryCanada => 'カナダ';

  @override
  String get countryChina => '中国';

  @override
  String get countryFrance => 'フランス';

  @override
  String get countryGermany => 'ドイツ';

  @override
  String get countryHongKong => '香港';

  @override
  String get countryIndia => 'インド';

  @override
  String get countryIndonesia => 'インドネシア';

  @override
  String get countryItaly => 'イタリア';

  @override
  String get countryJapan => '日本';

  @override
  String get countryMacau => 'マカオ';

  @override
  String get countryMalaysia => 'マレーシア';

  @override
  String get countryNetherlands => 'オランダ';

  @override
  String get countryNewZealand => 'ニュージーランド';

  @override
  String get countryPhilippines => 'フィリピン';

  @override
  String get countrySingapore => 'シンガポール';

  @override
  String get countrySouthKorea => '韓国';

  @override
  String get countrySpain => 'スペイン';

  @override
  String get countrySwitzerland => 'スイス';

  @override
  String get countryTaiwan => '台湾';

  @override
  String get countryThailand => 'タイ';

  @override
  String get countryUnitedArabEmirates => 'アラブ首長国連邦';

  @override
  String get countryUnitedKingdom => 'イギリス';

  @override
  String get countryUnitedStates => 'アメリカ';

  @override
  String get countryVietnam => 'ベトナム';

  @override
  String get excelColumnHeaderCity => '市区町村';

  @override
  String get excelColumnHeaderLocation => '場所____________________';

  @override
  String get location => '場所';

  @override
  String get mapCoordinateBackfill => '地図座標を補完';

  @override
  String get mapCoordinateBackfillFailed => '地図座標を補完できませんでした。後でもう一度お試しください。';

  @override
  String mapCoordinateBackfillResult(int saved, int remaining, String coverage) {
    return '$saved件を保存、残り$remaining件、カバー率$coverage%。';
  }

  @override
  String get openMap => 'ナビゲーション';

  @override
  String get openEventLink => 'リンクを開く';

  @override
  String get selectCity => '都市を選択';

  @override
  String get switchToMap => '地図に切り替え';

  @override
  String get weatherClear => '晴れ';

  @override
  String get weatherDrizzle => '霧雨';

  @override
  String get weatherForecast => '天気予報';

  @override
  String get weatherMaximum => '最高';

  @override
  String get weatherMinimum => '最低';

  @override
  String get weatherMist => '霧';

  @override
  String get weatherRain => '雨';

  @override
  String get weatherSnow => '雪';

  @override
  String get weatherTemperature => '気温';

  @override
  String get weatherThunderstorm => '雷雨';

  @override
  String get eventMemory => '思い出';

  @override
  String get memoryAdd => '思い出を追加';

  @override
  String get addRecordToMemoryHint => '思い出に記録を追加';

  @override
  String get expandToAddRecordHint => '展開して記録を追加';

  @override
  String get memoryAddError => 'もう一度思い出を追加しますか';

  @override
  String get calendarMemoryOverwriteTitle => '既存の思い出を上書きしますか？';

  @override
  String get calendarMemoryCreateAction => '思い出を追加';

  @override
  String get calendarMemoryOverwriteAction => '思い出を上書き';

  @override
  String get calendarMemorySourceUnchanged => '元の予定は変更されず、完了にもなりません。';

  @override
  String get calendarMemoryOverwriteDetails => '既存の思い出の名前、日時、場所、説明、タグ、写真、リンク、選択した日の子予定が置き換わります。これらの項目の編集内容は失われます。';

  @override
  String get calendarMemoryLookupFailed => 'この予定が思い出に追加済みか確認できませんでした。保存されていません。';

  @override
  String get calendarMemoryUpdated => '思い出を更新しました。';

  @override
  String get memoryAddOk => '✅ 思い出が追加されました';

  @override
  String memoryCountForDay(int count) {
    return '思い出$count件';
  }

  @override
  String memoryCountForMonth(int count) {
    return '今月$count件';
  }

  @override
  String memoryJourneySummary(int memoryCount, int dayCount, int cityCount) {
    return '読み込み済みの思い出$memoryCount件・$dayCount日・$cityCount都市';
  }

  @override
  String get memoryTrace => '思い出の回廊';

  @override
  String get memoryTraceZero => 'さあ、思い出を追加しよう！';

  @override
  String get memoryNoFilterResults => '条件に一致する思い出がありません。';

  @override
  String get memoryMapCities => '都市ごとの思い出';

  @override
  String get memoryMapNoCities => '条件に一致する都市がありません。検索条件や日付を変更してください。';

  @override
  String get memoryNextPageFailed => '次のページを読み込めませんでした。';

  @override
  String get memoryNoPhoto => '写真はありません';

  @override
  String get memoryPhotoAdd => '写真を追加';

  @override
  String get memoryPhotoReplace => '写真を差し替える';

  @override
  String get memoryPhotoRemove => '写真を削除';

  @override
  String get memoryPhotoPreviewTitle => '新しい写真を確認';

  @override
  String get memoryPhotoUse => 'この写真を使う';

  @override
  String get memoryPhotoReadFailed => 'この写真を読み込めませんでした。';

  @override
  String get memoryPhotoMissingOriginal => '元の写真が読み込まれていません。写真を残すには、思い出を開き直してから保存してください。';

  @override
  String get accountAlreadyExists => 'アカウントはすでに存在します';

  @override
  String get accountCreate => '作成';

  @override
  String get changeAccountImage => 'アカウント画像を変更';

  @override
  String get createAccountingAccount => '家計簿アカウントを追加';

  @override
  String get createPointsAccount => 'ポイントアカウントを追加';

  @override
  String get accountDefault => 'デフォルト';

  @override
  String accountDeleteConfirmation(String name) {
    return '$name を削除しますか？';
  }

  @override
  String get accountingSpeechHint => '例：金額を追加／減算';

  @override
  String get accountingSpeechExample => 'タップして話します。例：昼食の支出 120、給与の収入 30,000';

  @override
  String get accountListEmpty => 'アカウントがまだ作成されていません。作成してから選択してください。';

  @override
  String get ledgerAccountOverviewEmpty => 'このカテゴリにはまだ自分のアカウントがありません。';

  @override
  String get ledgerAccountSearchEmpty => '一致するアカウントがありません。別のキーワードをお試しください。';

  @override
  String get accountListLoadFailed => 'アカウント一覧を読み込めませんでした。しばらくしてからもう一度お試しください';

  @override
  String get ledgerQuickAccountMissing => 'このアカウントが見つかりません。選び直してください。';

  @override
  String get memoryExportCloudScope => '今日の29日前から2年後までのクラウド上の思い出を出力します。';

  @override
  String get memoryExportDeviceScope => 'この端末で現在のアカウントが利用できるすべての思い出を出力します。日付の制限はありません。';

  @override
  String get memoryExportFiltersIgnored => '現在の検索条件、都市、日付の絞り込みは適用されません。';

  @override
  String get memoryExportNotBackup => 'このExcelファイルは完全なバックアップではありません。';

  @override
  String get memoryExportEmpty => '出力できる思い出がありません。';

  @override
  String get accountMaster => 'グループ';

  @override
  String get accountName => 'アカウント名';

  @override
  String get accountNew => '新しいアカウント';

  @override
  String get accountPersonal => '個人的';

  @override
  String get accountProject => '旅';

  @override
  String get accountRecords => '収支記録';

  @override
  String get accountSwitchCurrency => '通貨を切り替え';

  @override
  String get currencyLabel => '通貨単位';

  @override
  String get editRecord => '明細を編集';

  @override
  String get homeInsightConnectAccounts => '収支とポイントのアカウントを選ぶと、予定の完了時にまとめて振り返れます。';

  @override
  String get quickAddAccounting => 'かんたん収支記録';

  @override
  String get recordAllCategories => 'すべてのカテゴリ';

  @override
  String get recordCategoryArts => '美育';

  @override
  String get recordCategoryBonus => '賞与';

  @override
  String get recordCategoryClothing => '衣類';

  @override
  String get recordCategoryEducation => '教育';

  @override
  String get recordCategoryEntertainment => '娯楽';

  @override
  String get recordCategoryFitness => '体育';

  @override
  String get recordCategoryFood => '食費';

  @override
  String get recordCategoryHousing => '住居';

  @override
  String get recordCategoryIntelligence => '知育';

  @override
  String get recordCategoryInvestmentIncome => '投資収入';

  @override
  String get recordCategoryOtherIncome => 'その他の収入';

  @override
  String get recordCategoryRefund => '返金';

  @override
  String get recordCategoryReserved => '保持項目';

  @override
  String get recordCategorySalary => '給与';

  @override
  String get recordCategoryTransportation => '交通';

  @override
  String get recordCategoryUncategorized => '未分類';

  @override
  String get recordCategoryVirtue => '徳育';

  @override
  String get recordDate => '日付';

  @override
  String get ledgerSummaryTitle => '期間のまとめ';

  @override
  String get ledgerSummaryScope => '小計は表示中のページだけでなく、条件に一致するすべての記録を集計します。';

  @override
  String get ledgerUndated => '日付なし';

  @override
  String get recordNetChange => '差引変動';

  @override
  String get recordPleaseConfirm => '確認してください';

  @override
  String get tapToEditRecordHint => 'タップしてデータを編集';

  @override
  String get recordPrimaryCategory => 'カテゴリ';

  @override
  String get recordSearchHint => '説明またはサブカテゴリを検索';

  @override
  String get recordSecondaryCategory => 'サブカテゴリ（任意）';

  @override
  String get recordSubmit => '送信';

  @override
  String get recordTime => '時刻';

  @override
  String get recordValue => '値';

  @override
  String get selectAccount => 'アカウントを選択';

  @override
  String get todayIncomeExpense => '本日の収支';

  @override
  String get eventPointDecrease => '減点';

  @override
  String get eventPointIncrease => '加点';

  @override
  String get pointGroup => 'グループ';

  @override
  String get pointsRecord => 'ポイント記録';

  @override
  String get pointsSpeechHint => '例：ポイントを追加／減算';

  @override
  String get pointsSpeechExample => 'タップして話します。例：運動で 10 ポイント加算、遅刻で 2 ポイント減算';

  @override
  String get pointsUnit => 'ポイント';

  @override
  String get quickAddPoints => 'かんたんポイント記録';

  @override
  String get todayPoints => '今日のポイント';

  @override
  String get totalPoints => '合計ポイント';

  @override
  String get activeQuestion => '使用中';

  @override
  String get addQuestion => '問題を追加';

  @override
  String get adminQuestionBank => '管理者の問題集';

  @override
  String get allQuestionStatuses => 'すべての状態';

  @override
  String get completedGrammarQuestion => '答えを含む完成した問題（例：We are young）';

  @override
  String get customQuestionGroup => '＋新しいカテゴリーを作成';

  @override
  String get deactivateQuestion => '問題を無効化';

  @override
  String get duplicateQuestion => '同じ問題と答えが選択した問題グループにすでに存在します。';

  @override
  String get editQuestion => '問題を編集';

  @override
  String get game => 'ゲーム';

  @override
  String get gameFailed => '失敗';

  @override
  String get gameContinue => '続きをプレイ';

  @override
  String get gameChoose => 'ゲームを選ぶ';

  @override
  String get gameManagement => '問題バンクとレベルの管理';

  @override
  String get gameProgressNote => 'プレイノート';

  @override
  String get gameResumeUnknown => '以前の記録には問題バンクが保存されていません。ゲーム、問題バンク、レベルを選んでください。';

  @override
  String get gameSelectionExpired => '以前の選択は利用できません。ゲーム、問題バンク、レベルを選び直してください。';

  @override
  String get gameBankNotDownloaded => 'この問題バンクは端末にダウンロードされていません。';

  @override
  String get gameBankNoPlayable => 'このレベルでプレイできる問題がありません。';

  @override
  String get gameBankReadFailed => '問題バンクを読み込めませんでした。選択を変えずに再試行できます。';

  @override
  String get gameLevel => 'レベル';

  @override
  String get gameRoundTryAgain => 'もう一度挑戦';

  @override
  String get gameRoundBackToLevels => 'レベル選択に戻る';

  @override
  String get gameRoundBonus => 'ボーナスチャレンジ';

  @override
  String get gameRoundPracticeOnly => 'オフライン練習・進捗には反映されません';

  @override
  String get gameLevelPickerTitle => 'レベルを選択';

  @override
  String get gameLevelBuiltIn => '組み込みレベル';

  @override
  String get gameLevelCurrent => '現在の選択';

  @override
  String get gameLevelLastPlayed => '前回プレイ';

  @override
  String get gameLevelLocked => '未解放';

  @override
  String get gameLevelPassed => 'クリア済み';

  @override
  String get gameLevelCheckOnStart => '開始時に問題を確認';

  @override
  String get gameLevelPlayable => 'プレイ可能';

  @override
  String get gameNoRecords => 'ゲーム記録はありません';

  @override
  String get gameUnlockedLevels => '解放済みレベル';

  @override
  String get gameHistoryAttempts => 'プレイ回数';

  @override
  String get gameHistoryPasses => 'クリア回数';

  @override
  String get gameHistoryBest => '最高スコア';

  @override
  String get gameHistoryScope => '集計は表示済みの記録のみです。オフライン練習は含みません。';

  @override
  String get gameHistoryTitle => 'プレイ履歴';

  @override
  String get gameHistoryUnknownDate => '日付の記録なし';

  @override
  String get gameHistoryAppendFailed => '以前の記録を読み込めませんでした。';

  @override
  String get gamePassed => 'クリア！';

  @override
  String get puzzleChallengePrompt => '追加の言語チャレンジに挑戦しますか？';

  @override
  String gameProgressSummary(int passed, int total) {
    return '$totalステージ中$passedステージクリア';
  }

  @override
  String gameRecentBestScore(String score) {
    return '最近の最高 $score';
  }

  @override
  String gameRecentPracticeSummary(int attempts, int passed) {
    return '最近$attempts回練習、$passed回クリア';
  }

  @override
  String get gameScore => 'スコア';

  @override
  String gameScoreValue(num score) {
    return 'スコア：$score';
  }

  @override
  String get gameStart => '開始';

  @override
  String gameTitleScore(String game, num score) {
    return '$game（$score/100）';
  }

  @override
  String get grammarAnswerMustAppear => '空欄を自動作成するため、完成した問題に正解を含めてください。';

  @override
  String get grammarBaseWord => '単語の原形（例：head）';

  @override
  String get grammarQuestionHelp => '一般文法では We are young のような完成した文を入力すると、are が自動的に空欄になります。plural カテゴリーでは head と heads だけを入力します。';

  @override
  String get inactiveQuestion => '無効';

  @override
  String get japaneseTranslationQuestionHelp => '問題に日本語、正解に翻訳を入力します。同じグループに3問以上作成してください。';

  @override
  String get koreanTranslationQuestionHelp => '問題に韓国語、正解に翻訳を入力します。同じグループに3問以上作成してください。';

  @override
  String get leaveGameConfirmation => 'ゲームを終了して前のページに戻りますか？';

  @override
  String get gameExitTitle => 'このラウンドを終了しますか？';

  @override
  String get gameExitKeepPlaying => 'プレイを続ける';

  @override
  String get gameExitLeave => '終了する';

  @override
  String get gameExitRestartNotice => 'このラウンドは途中から再開できません。次回はレベルの最初から始まります。';

  @override
  String get gameExitScoreUnavailable => '今回のスコア：—';

  @override
  String gameExitRoundScore(num score) {
    return '今回のスコア：$score';
  }

  @override
  String get localQuestionBankOnly => '本体モードでは、この端末の個人問題集のみ使用できます。管理者問題集は利用できません。';

  @override
  String get monominoGameTitle => 'モノミノゲーム';

  @override
  String get myQuestionBank => '自分の問題集';

  @override
  String get myQuestionBankEmpty => 'このレベルで使用できる問題がありません。先に問題を追加してください。';

  @override
  String get myQuestions => '自分の問題を見る';

  @override
  String get questionSearchGuidance => 'まず検索し、結果がない場合は問題を追加できます';

  @override
  String get jumpToScheduleSection => '今後の予定セクションへ移動';

  @override
  String get jumpToAccountingSection => '家計簿セクションへ移動';

  @override
  String get jumpToPointsSection => 'ポイントセクションへ移動';

  @override
  String get newQuestionGroup => '新しいカテゴリー名';

  @override
  String get noMyQuestions => 'このゲームにはまだ問題を追加していません。';

  @override
  String get polyominoGameTitle => 'ポリオミノゲーム';

  @override
  String get puzzleMapTitle => '地図パズル';

  @override
  String get question => '問題';

  @override
  String get questionAdded => '問題を自分の問題集に追加しました';

  @override
  String get questionBank => '問題集';

  @override
  String get questionBankInsufficient => '選択した問題集には、このレベルで使用できる問題が足りません。';

  @override
  String get questionDeactivated => '問題を無効化しました。';

  @override
  String get questionDeleted => '問題を削除しました';

  @override
  String get questionExample => '問題の例';

  @override
  String get questionGroup => '問題グループ';

  @override
  String get questionGroupLevelNumber => 'カテゴリー末尾の level 数字（空欄は 1）';

  @override
  String get questionGroupLevelRange => 'level 数字は 1 から 30 の範囲で入力してください。';

  @override
  String get questionHasAnswersDeleteBlocked => 'この問題には解答履歴があるため削除できません。代わりに無効化できます。';

  @override
  String get questionReactivated => '問題を再有効化しました。';

  @override
  String get questionStatus => '問題の状態';

  @override
  String get questionNotebookAnswers => '答えを表示・非表示';

  @override
  String questionNotebookLevel(int level) {
    return 'レベル $level から開きました・一覧は全レベル対象';
  }

  @override
  String get questionDraftPreview => '下書きのプレビュー';

  @override
  String get questionDraftPreviewEmpty => '問題または答えを入力するとプレビューが表示されます。';

  @override
  String get questionEditorExamples => '作成のヒントと例';

  @override
  String get questionEditorOptionalFeedback => 'フィードバック（任意）';

  @override
  String questionEditorEntryLevel(int level) {
    return 'レベル $level から開きました';
  }

  @override
  String get questionNotebookAllGroups => 'すべての分類';

  @override
  String get questionNotebookNoMatches => '条件に一致する問題はありません';

  @override
  String get questionNotebookAppendFailed => '次のページを読み込めませんでした。';

  @override
  String get questionStatusUpdateFailed => '問題の状態を更新できませんでした。もう一度お試しください。';

  @override
  String get questionUpdated => '問題を更新しました';

  @override
  String get reactivateQuestion => '問題を再有効化';

  @override
  String get recordCategorySocial => '群育';

  @override
  String get translationAdventureTitle => '翻訳ことば集め';

  @override
  String get scratchGameTitle => 'ブロック指令';

  @override
  String get scratchMazeTitle => 'ブロック迷路';

  @override
  String get sentenceOrWord => '完成した単語または正しい文';

  @override
  String get sentenceQuestionHelp => 'mother や I love apples のように、完成した単語または正しい文だけを入力してください。並べ替え形式に自動変換されます。';

  @override
  String get socialTitle => 'ソーシャル';

  @override
  String get speakingQuestionHelp => '読み上げる単語または文を入力してください。例：Nice to meet you。';

  @override
  String get threeQuestionsRequired => 'このレベルで使用できる問題が、問題集全体で3問以上必要です。';

  @override
  String get translationQuestionHelp => '問題に原文、正解に翻訳を入力します。同じグループに3問以上作成すると、誤答を2つ生成できます。';

  @override
  String get translationTitle => '翻訳';

  @override
  String get wordSearchQuestionHelp => '問題に英単語、正解に意味を入力します。例：apple／りんご。';

  @override
  String get wordSentenceBuilderTitle => '単語と文の組み立て';

  @override
  String get adminUserExistingPlans => '既存のユーザー料金版';

  @override
  String get adminVendorExistingPlans => '既存の料金バージョン';

  @override
  String get businessHours => '営業時間';

  @override
  String get businessPlan => 'ビジネスプラン';

  @override
  String get dataCleanupLocalExplanation => '端末データは無制限です。この端末の個人データをすべて削除できます。';

  @override
  String get planTitle => 'プランのタイトル';

  @override
  String get selectTemplate => 'テンプレートを選択';

  @override
  String get untitledPlan => '無題のプラン';

  @override
  String vendorCurrentPlan(String plan) {
    return '現在のプラン：$plan';
  }

  @override
  String get vendorPlanAnalyticsUnavailable => 'このプランには効果分析が含まれません';

  @override
  String vendorPlanAnalyticsDays(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '直近 $countString 日間の分析';
  }

  @override
  String get vendorPlanCustomName => 'カスタムプラン';

  @override
  String get vendorPlanFreeName => '無料プラン';

  @override
  String get vendorPlanGrowthName => '成長プラン';

  @override
  String get vendorPlanPartnerName => 'パートナープラン';

  @override
  String get vendorViewPlans => 'プランを見る';

  @override
  String get privateFeatureAccessTitle => 'プライベート機能のアクセス';

  @override
  String get privateFeatureStockForAdmins => '他の管理者にも株式機能を許可';

  @override
  String get privateFeatureHandbookForAdmins => '他の管理者にも Mina 手帳を許可';

  @override
  String get privateFeatureAccessDescription => '変更できるのはこのアカウントだけです。他の管理者は自分の手帳のみオンラインで利用できます。';

  @override
  String get privateFeatureAccessSaveFailed => '設定を保存できませんでした。もう一度お試しください。';

  @override
  String get stock => 'ストック';

  @override
  String stockClosingPrice(String value) {
    return '終値：$value';
  }

  @override
  String get stockDashboardTitle => '📊 市場ダッシュボード';

  @override
  String get stockForeignBuy => '外国人投資家買い越しランキング';

  @override
  String get stockForeignSell => '外国人投資家売り越しランキング';

  @override
  String get stockReadTimeout => '読み込みがタイムアウトしました。再試行してください。';

  @override
  String get stockSourceCloud => 'クラウドデータ';

  @override
  String get stockSourceBackend => 'サーバーデータ';

  @override
  String get stockLoadFailed => '株式データを読み込めませんでした。もう一度お試しください。';

  @override
  String get stockNet => '差引';

  @override
  String get stockNoData => '現在表示できる株式データはありません。';

  @override
  String get stockRetry => '最新データを読み込む';

  @override
  String get stockSelectDate => '株価日付';

  @override
  String get stockThousandLots => '千ロット';

  @override
  String stockTradingVolume(String value) {
    return '出来高：$valueロット';
  }

  @override
  String get stockUpdateFailed => '株式データの更新に失敗しました。前回利用可能なデータを表示しています。';

  @override
  String get stockUpdateInProgress => '株式データとモデルを更新しています。完了後、新しい結果が自動的に表示されます。';

  @override
  String get stockUpdateSucceeded => '株式データとモデルの更新が完了しました。';

  @override
  String get feedback => 'フィードバック';

  @override
  String get feedbackContent => '内容';

  @override
  String feedbackProcessedBy(String name, String time) {
    return '$name が $time に対応';
  }

  @override
  String get feedbackPurpose => '目的';

  @override
  String get feedbackRequired => '目的と内容を入力してください。';

  @override
  String feedbackSendFailed(String error) {
    return 'フィードバックを送信できません：$error';
  }

  @override
  String get feedbackSent => 'フィードバックを送信しました。';

  @override
  String get statusCompleted => '完了';

  @override
  String get statusInProgress => '進行中';

  @override
  String get statusPending => '未処理';

  @override
  String get acceptLegalTermsRequired => '登録する前に、プライバシーポリシーと利用規約に同意してください。';

  @override
  String get accountDeletionCancellationPending => '取消申請は管理者の確認待ちです。';

  @override
  String get accountDeletionCancellationSubmitted => '取消申請を送信しました。管理者の確認待ちです。';

  @override
  String get accountDeletionCancelRequest => '申請を取り消す';

  @override
  String get accountDeletionCompleted => '削除申請を管理者に送信しました。';

  @override
  String accountDeletionFailed(Object message) {
    return 'アカウントの削除に失敗しました: $message';
  }

  @override
  String get accountDeletionPending => '申請中';

  @override
  String get accountDeletionPendingDescription => 'アカウント削除申請は管理者の確認待ちです。削除を取りやめる場合は、申請の取消を依頼できます。';

  @override
  String get accountDeletionRequestDescription => '申請は管理者に送られ、管理者が承認した後にアカウントとデータが削除されます。';

  @override
  String get accountMenuAccountDeletion => 'アカウントを削除';

  @override
  String get accountDeletionAdminReviewHint => 'アカウントとデータの削除申請を管理者へ送信します。';

  @override
  String get accountMenuDataExport => 'データを出力';

  @override
  String get adminAccountDeletionCancellationConfirmed => '取消を確認し、元の削除申請を削除しました。';

  @override
  String get adminAccountDeletionCancellationRequested => 'ユーザーがアカウント削除の取消を申請しました。';

  @override
  String get adminAccountDeletionCompleted => 'アカウントと関連データを削除しました。';

  @override
  String get adminAccountDeletionConfirmCancellation => '取消を確認';

  @override
  String get agreeToLegalTermsPrefix => '次の内容を読み、同意します：';

  @override
  String dataExportCompleted(Object path) {
    return 'データを出力しました: $path';
  }

  @override
  String dataExportFailed(Object message) {
    return 'データの出力に失敗しました: $message';
  }

  @override
  String get dataExportIncludedPages => 'ダウンロード内容：カレンダー、思い出、支出、ポイント。';

  @override
  String get dataExportRequestDescription => '個人データを Excel でダウンロードします。おすすめイベントとスポットは含まれません。対象データは Excel 内で確認できます。';

  @override
  String get dataExportSummarySheet => 'エクスポート概要';

  @override
  String get exportExcel => 'Excelにエクスポート';

  @override
  String get exportFailed => '❌ エクスポート失敗';

  @override
  String get exportInProgress => '❌ 以前のファイルのエクスポートはまだ進行中です。';

  @override
  String get exportSuccess => '✅ エクスポート成功';

  @override
  String get legalDocumentRead => '閲覧済み';

  @override
  String get legalDocumentReadComplete => '閲覧が完了しました';

  @override
  String get legalTermsConnector => 'と';

  @override
  String get noEventsToExport => '❌ エクスポートするイベントがありません';

  @override
  String get notSupportExport => '⚠️ このプラットフォームではエクスポート非対応です';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get readLegalTermsRequired => '同意する前に、プライバシーポリシーと利用規約を最後までお読みください。';

  @override
  String get requestAccountDeletion => 'アカウント削除を申請';

  @override
  String get requestDataExport => '個人データのエクスポートを申請';

  @override
  String get termsOfService => '利用規約';

  @override
  String get totalIncomeExpense => '総収支';

  @override
  String get monthlyIncomeExpense => '今月の収支';

  @override
  String get monthlyPoints => '今月のポイント';

  @override
  String get recordStatistics => '統計';

  @override
  String get viewCharts => 'グラフを見る';

  @override
  String get cumulativeMonthly => '累積合計';

  @override
  String get monthlyNet => '月別純増減';

  @override
  String get lastTwelveMonths => '直近12か月';

  @override
  String get statisticsPeriodNet => '期間の純増減';

  @override
  String get statisticsAccountTotal => 'アカウント全体の合計';

  @override
  String get statisticsTapMonth => '月を選ぶと数値を確認できます';

  @override
  String get invalidEventDateRange => '終了日は開始日より前にできません。';

  @override
  String get eventScheduleDateUnset => '日付未設定';

  @override
  String get eventScheduleTimeUnset => '時刻未設定';

  @override
  String get eventScheduleCrossDay => '日付をまたぐ';

  @override
  String eventScheduleTimeAligned(String time) {
    return '終了時刻 $time が開始前だったため、開始時刻に合わせました。';
  }

  @override
  String get activityPerformance => '活動の効果';

  @override
  String get attractionPerformance => 'スポットの効果';

  @override
  String get viewPerformance => '効果を見る';

  @override
  String get personalActivityPerformanceHint => '自分が作成した活動の効果';

  @override
  String get personalActivityPerformanceTitle => '自分の活動の効果';

  @override
  String get personalAttractionPerformanceHint => '自分が作成したスポットの効果';

  @override
  String get personalAttractionPerformanceTitle => '自分のスポットの効果';

  @override
  String get performanceActive => '期限前';

  @override
  String get performanceExpiryMonth => '終了月';

  @override
  String get performanceOverview => '反応の概要';

  @override
  String get performanceContents => 'コンテンツ詳細';

  @override
  String get performancePeriodHint => '月を選ぶと、その月に終了する内容のみ表示します。「期限前」は月の選択を解除し、期限前の全内容を表示します。数値は累計です。';

  @override
  String get performanceNoExpiry => '終了日未設定';

  @override
  String get performanceSearchHint => '名前または市区町村';

  @override
  String get performanceHideZeroHint => '統計データのないコンテンツは表示しません。';

  @override
  String get performanceTimeout => '検索がタイムアウトしました。再試行するか条件を絞ってください。';

  @override
  String get statisticsNoData => '表示できるデータがありません';

  @override
  String get performanceMetricShareHint => '割合：この項目／絞り込み合計';

  @override
  String performanceMetricShareLabel(String metric) {
    return '$metric：この項目／絞り込み合計';
  }

  @override
  String get performanceMetricShareExplanation => '分子はこの項目の数値、分母は現在の月と検索条件で絞り込んだ同じ指標の合計です。例：25／100 は25%を表します。ユニーク訪問者数ではありません。';

  @override
  String get recommendationReport => 'コンテンツを報告';

  @override
  String get recommendationReportCopyright => '著作権侵害';

  @override
  String get recommendationReportInappropriate => '不適切な内容';

  @override
  String get recommendationBlockAuthor => '投稿者をブロック';

  @override
  String get recommendationBlockExplanation => 'この投稿者のおすすめを非表示にします。アカウント設定で解除できます。';

  @override
  String get recommendationReportExplanation => '報告すると、管理者が再審査するまでこの投稿は一時的に非公開になります。';

  @override
  String get recommendationModerationFailed => '操作に失敗しました。再度お試しください。';

  @override
  String get recommendationAuthorBlocked => '投稿者をブロックしました。';

  @override
  String get recommendationReportSent => '報告を送信しました。再審査まで非公開です。';

  @override
  String get recommendationReports => 'コンテンツの報告';

  @override
  String get recommendationBlockedAuthors => 'ブロックした投稿者';

  @override
  String get recommendationSubmissionRightsReminder => '本文、カバー画像、関連イベントの素材は、自作か、公開の許可を得たものを使用してください。出典の明記やリンクでは許可の代わりになりません。 審査では投稿情報が揃っているかを確認します。公開許可を確認するものではありません。';

  @override
  String get recommendationAuthorUnpublish => '非公開にする';

  @override
  String get recommendationAuthorUnpublishHint => '投稿は削除されず、公開おすすめ一覧から外れます。再公開には管理者の再審査が必要です。';

  @override
  String get recommendationAuthorUnpublished => '投稿を非公開にしました。';

  @override
  String get recommendationAuthorUnpublishFailed => '投稿を非公開にできませんでした。もう一度お試しください。';

  @override
  String get recommendationPrivateSubmissionHint => 'この投稿は一般には公開されていません。';

  @override
  String get recommendationDismissReport => '報告を閉じる';

  @override
  String get recommendationUnblock => 'ブロックを解除';

  @override
  String get recommendationReusePermission => '再利用の許可';

  @override
  String get recommendationReuseHelp => '公開前に利用根拠とクレジットを記録してください。内容の審査は別途行います。';

  @override
  String get recommendationReuseEvidence => '出典と許可、または事実情報のみを使う根拠';

  @override
  String get recommendationReuseCredit => '読者に表示するクレジット';

  @override
  String get recommendationReuseApprovalRequired => '公開する前に、この内容の再利用許可を確認してください。';

  @override
  String get recommendationReuseRequired => '必須';

  @override
  String get recommendationRevokeReuse => '再利用許可を取り消す';

  @override
  String get recommendationPostingSuspended => '現在は投稿できません。管理者にお問い合わせください。';

  @override
  String get recommendationPostingSuspensions => '投稿停止一覧';

  @override
  String get recommendationSuspendPosting => '投稿を停止';

  @override
  String get recommendationRestorePosting => '投稿を再開';

  @override
  String get recommendationKeepUnpublished => '非公開のままにする';

  @override
  String get recommendationRepublish => '再公開';

  @override
  String get recommendationManualReviewExplanation => '通常審査に切り替える前に、本文、カバー画像、関連イベントを削除してください。基本情報と元ページへのリンクのみが残り、保存後も非公開です。素材を残す場合は再利用審査を継続してください。';

  @override
  String get recommendationManualReviewCleanDraftRequired => '通常審査に切り替えるには本文、カバー画像、関連イベントを削除するか、再利用審査を継続してください。';

  @override
  String get recommendationKeepReuseReview => '再利用審査を維持';

  @override
  String get recommendationManualReview => '通常審査に切り替え';

  @override
  String get puzzleMapCredits => '地図の出典とライセンス';

  @override
  String get puzzleMapChanges => 'Life Pilot は原図を PNG に変換し、クレジットを追加して、ゲーム内でパズルに分割します。改変版も同じライセンスです。';

  @override
  String get puzzleMapOriginal => 'Wikimedia Commons の原図';

  @override
  String get puzzleMapDownload => '改変版 PNG をダウンロード';

  @override
  String get puzzleMapDownloadFailed => '地図を書き出せませんでした。';

  @override
  String get recommendationAlreadyReported => 'この投稿はすでに報告済みです。';

  @override
  String get recommendationReviewLoadMore => '次の通報を読み込む';

  @override
  String get recommendationReviewVersionChanged => '内容が変更されました。通報は審査待ちのままです。最新の内容を確認してから、公開するかどうかを決めてください。';

  @override
  String get recommendationMaterialsReviewHint => '本文、カバー、関連イベントの情報が揃っているか確認してください。審査は権利の認証ではありません。再利用許可が必要な場合は、根拠を記録してから公開してください。';

  @override
  String recommendationReviewSource(String value) {
    return '出典：$value';
  }

  @override
  String get recommendationReviewNoImportSource => 'インポート元の記録なし';

  @override
  String recommendationReviewCredit(String value) {
    return '公開時のクレジット：$value';
  }

  @override
  String get recommendationReviewCreditMissing => '未記入';

  @override
  String get recommendationReviewSourceHint => '公開前に出典とクレジットを照合してください。クレジットは許可の代わりにはなりません。';

  @override
  String get recommendationReviewSourceUnavailable => 'この審査では出典とクレジットを取得できません。';

  @override
  String recommendationReviewAcquisition(String value) {
    return '取得状況：$value';
  }

  @override
  String get recommendationReviewAcquisitionVerified => '取得を承認済み。公開利用の許可ではありません';

  @override
  String get recommendationReviewAcquisitionProvisional => '暫定有効。取得・一時保存の根拠は未確認';

  @override
  String get recommendationReviewAcquisitionNotAllowed => '現在取得未承認、または取得停止中';

  @override
  String get recommendationReviewAcquisitionUnknown => '状況を取得できません';

  @override
  String get eventRefreshSourceResults => '取得元ごとの更新結果';

  @override
  String get eventRefreshSourceResultsHint => '今回試行した取得元を表示します。読み込み数は解析後の件数です。未確認の行が保存済みの場合もあります。';

  @override
  String get eventRefreshSourceReadFailed => '読み込み失敗';

  @override
  String get eventRefreshSourceWriteUnconfirmed => '処理未完了';

  @override
  String get eventRefreshSourceEmpty => '取り込めるイベントなし';

  @override
  String get eventRefreshSourceSucceeded => '読み込み完了';

  @override
  String eventRefreshSourceFetched(String value) {
    return '読み込み：$value';
  }

  @override
  String eventRefreshSourceInserted(String value) {
    return '追加：$value';
  }

  @override
  String eventRefreshSourceDuplicates(String value) {
    return '重複：$value';
  }

  @override
  String eventRefreshSourceRejected(String value) {
    return '除外：$value';
  }

  @override
  String eventRefreshSourceFailedCount(String value) {
    return '失敗・未確認：$value';
  }

  @override
  String get recommendationReviewBody => '本文を確認済み';

  @override
  String get recommendationReviewCover => 'カバー画像を確認済み';

  @override
  String get recommendationReviewSubEvents => '関連イベントの文章と画像を確認済み';

  @override
  String get recommendationExternalCoverLinkOnly => '外部のカバー画像は埋め込みません。リンクがある場合は元のサイトをご覧ください。';

  @override
  String get copyrightContact => '著作権の通知・異議申立て窓口';

  @override
  String get darkNotebookMode => '手帳のダークモード';

  @override
  String get recommendationNoMatches => '条件に一致するおすすめはありません。';

  @override
  String get recommendationFavorite => 'お気に入り';

  @override
  String get recommendationOpenSource => '元のサイトを開く';

  @override
  String get ledgerCurrentFilters => '現在の絞り込み';

  @override
  String get ledgerSourceSchedule => '予定';

  @override
  String get ledgerAllAccountEntries => '口座のすべての明細';

  @override
  String get ledgerAccountFilteredEntries => '口座の明細 · 現在の絞り込み';

  @override
  String get ledgerAllDates => 'すべての日付';

  @override
  String get ledgerFilterDates => '日付で絞り込む';

  @override
  String get ledgerClearDates => '日付をクリア';

  @override
  String get ledgerApplyDates => '適用';

  @override
  String get ledgerLoadMore => 'さらに読み込む';

  @override
  String get ledgerNextPageFailed => '次のページを読み込めませんでした';

  @override
  String get ledgerClearFilters => '絞り込みをすべて解除';

  @override
  String get ledgerNoRecords => '記録はまだありません';

  @override
  String get ledgerNoFilterMatches => '条件に一致する記録がありません';

  @override
  String get ledgerEntryCurrency => 'この記録の通貨';

  @override
  String get ledgerAccountMainCurrency => '口座の基本通貨';

  @override
  String get ledgerMainCurrencyUnavailable => '取得できません';

  @override
  String get ledgerNewMainCurrency => '新しいメイン通貨';

  @override
  String get ledgerCurrencyCodeSearch => '通貨コードを検索';

  @override
  String get ledgerCurrencyNoMatches => '一致する通貨がありません';

  @override
  String get ledgerRecordBackToToday => '今日に戻る';

  @override
  String get ledgerDiscardUnsentProposal => '未送信の提案を破棄';

  @override
  String get ledgerAmountInvalid => '0より大きい金額を入力してください。';

  @override
  String get ledgerPointsInvalid => '0より大きい整数のポイントを入力してください。';

  @override
  String get ledgerPointsProposalLimit => 'この方向の提案で許可されるポイントの上限を超えています。';

  @override
  String get ledgerDeleteEntireAccount => '口座全体を削除しますか？';

  @override
  String get ledgerKeepAccount => '口座を残す';

  @override
  String get ledgerAccountDeviceOnly => 'この端末のみ · 共有なし';

  @override
  String get ledgerDeleteAccountImpact => '口座は無効になり、一覧から消えます。既存の明細は削除されません。';
}
