// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get adminNewAccountStorageDefault => 'Default storage for new personal accounts';

  @override
  String get adminNewAccountStorageGuide => 'Save a default for future personal accounts. Existing accounts, saved choices and vendor accounts will not change.';

  @override
  String get newAccountStorageGuide => 'To move from Cloud to This Device, choose This Device in Data Storage and confirm. To move back, choose Cloud and confirm. The move requires a connection; the destination plan and its limits apply. Device data does not sync automatically.';

  @override
  String get offlineModeLabel => 'Offline';

  @override
  String get offlineImageUnavailable => 'This photo isn’t available offline.';

  @override
  String get offlineCopyAddress => 'Copy address';

  @override
  String get offlineCopyLink => 'Copy link';

  @override
  String get offlineReferenceCopied => 'Copied to clipboard';

  @override
  String get eventReferenceCopied => 'Copied';

  @override
  String get offlineUseDevice => 'Use this device offline';

  @override
  String get offlineSetPin => 'Set or reset offline PIN';

  @override
  String get offlineSetupHint => 'Choose an 8–12 digit PIN. Offline access lasts up to 7 days and never extends a paid plan.';

  @override
  String get offlinePin => 'Offline PIN';

  @override
  String get offlineConfirmPin => 'Confirm offline PIN';

  @override
  String get offlineUnlockFailed => 'The PIN is incorrect, access is temporarily locked, or offline permission expired.';

  @override
  String get offlinePinSaved => 'Offline PIN saved on this device. Signing out or switching storage does not erase it. Offline unlock requires an active offline authorization and This Device storage.';

  @override
  String get offlineNoEligibleAccounts => 'No account can currently be unlocked offline.';

  @override
  String get offlinePinSetupDirections => 'To set or reset your PIN, first sign in online in this app or browser. Open User Menu → Storage, choose This device, then select Set or reset offline PIN.';

  @override
  String get offlineLockSwitch => 'Lock and switch account';

  @override
  String get offlineOnlineSwitch => 'Return to sign-in (keep offline access)';

  @override
  String get offlineWorkspaceHint => 'Offline mode. Changes are saved only on this device.';

  @override
  String get offlineReconnectHint => 'If you are back online, sign in again with your account password.';

  @override
  String get offlineSetupFailed => 'Could not save the offline PIN. Check your account, connection, and local plan.';

  @override
  String get offlineInvalidValue => 'Enter a valid value.';

  @override
  String get subscriptionLocalFreeName => 'Free device plan';

  @override
  String get subscriptionLocalFreeFeature => 'You can add or edit device data for free. It does not automatically sync to other devices.';

  @override
  String get registrationStorageExplanation => 'An administrator sets the default storage location for new personal accounts. After signing in, go to Settings → Data Storage to view or change it.';

  @override
  String get homeUnfinishedPastSchedules => 'Unfinished events from the past 3 days';

  @override
  String get stockRunSelectedDate => 'Run for selected date';

  @override
  String get stockRunSelectedDateHint => 'Only the selected date is processed. Other dates are not deleted.';

  @override
  String get noMoreData => 'There’s no more data';

  @override
  String get ledgerDeclineShare => 'Stop viewing';

  @override
  String get ledgerDeclineShareExplanation => 'You will lose access to this shared account. The original account data will not be deleted.';

  @override
  String get ledgerDeclineShareConfirm => 'Stop viewing this shared account?';

  @override
  String get ledgerStopSharing => 'Stop sharing';

  @override
  String get ledgerStopSharingConfirm => 'Stop sharing this account?';

  @override
  String get ledgerAllowProposalsConfirm => 'Allow this person to submit change proposals?';

  @override
  String get ledgerStopProposalsConfirm => 'Stop accepting change proposals? Pending proposals will be rejected.';

  @override
  String get ledgerAllowImageChanges => 'Allow image changes';

  @override
  String get ledgerStopImageChanges => 'Stop image changes';

  @override
  String get ledgerAllowImageChangesConfirm => 'Allow this person to replace the account image directly without approval?';

  @override
  String get ledgerStopImageChangesConfirm => 'Stop allowing this person to change the account image?';

  @override
  String get sharedLedgerStatisticsUnavailable => 'Shared account statistics are not set up yet. Contact an administrator.';

  @override
  String get sharedLedgerStatisticsLoadFailed => 'Could not load shared account statistics.';

  @override
  String get adminReactivateAccount => 'Restore account';

  @override
  String get adminAccountReactivated => 'Account restored. The user can sign in again.';

  @override
  String get adminAccountReactivationPurgeStarted => 'Permanent deletion has started. This account cannot be restored.';

  @override
  String get previewAccountImage => 'Preview account image';

  @override
  String get accountImageMissing => 'No cover image yet.';

  @override
  String get accountImageReadFailed => 'Could not load this cover image.';

  @override
  String get accountImageChangeFailed => 'Could not change the cover. The previous image was kept.';

  @override
  String get ledgerSharedAccount => 'Shared account';

  @override
  String get accountPurgeMoreFiles => 'A batch of files was removed. The account remains disabled. Run deletion again to continue.';

  @override
  String get accountPurgeInProgress => 'This deletion is in progress. Try again later.';

  @override
  String get adminDisableAccount => 'Disable account';

  @override
  String get adminDisabledAccounts => 'Disabled accounts';

  @override
  String get accountDisabled => 'This account cannot be used.';

  @override
  String get ledgerSubmitProposal => 'Submit change proposal';

  @override
  String get ledgerProposalSent => 'Proposal sent. It is pending the owner\'s review.';

  @override
  String get ledgerStopProposals => 'Stop accepting proposals';

  @override
  String get ledgerApproveProposal => 'Approve proposal';

  @override
  String get ledgerRejectProposal => 'Reject proposal';

  @override
  String get ledgerShareAccount => 'Share account';

  @override
  String get ledgerSharedWithMe => 'Accounts shared with me';

  @override
  String get ledgerAllowProposals => 'Allow change proposals';

  @override
  String get ledgerPendingProposals => 'Pending proposals';

  @override
  String get adminSpecialAuthorization => 'Add special authorization';

  @override
  String get adminSpecialAuthorizationFee => 'Fee (TWD, 0 means free)';

  @override
  String get viewFeedbackScreenshots => 'View screenshots';

  @override
  String get noFeedbackScreenshots => 'No screenshots';

  @override
  String get refreshList => 'Refresh list';

  @override
  String get cloudDeleteUnconfirmedLocalCopyKept => 'Cloud cleanup could not be confirmed. Your local copy has been kept. Do not repeat the transfer; refresh and contact an administrator to verify the result.';

  @override
  String get cloudZeroHistoryTransferWarning => 'Your cloud plan does not retain individual answers. They will be omitted and their device copies removed after transfer succeeds. Game scores and progress will still be transferred.';

  @override
  String cloudHistoryOmitted(int count) {
    return 'Moved to cloud; $count individual answer records were omitted under your plan.';
  }

  @override
  String get billingCycle => 'Billing cycle';

  @override
  String get billingMonthly => 'Monthly';

  @override
  String get billingQuarterly => 'Quarterly';

  @override
  String billingMonthlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return 'NT\$$priceString per month';
  }

  @override
  String get billingPeriodPrice => 'Price per billing period (TWD)';

  @override
  String get cloudAnswerRetention => 'Cloud answer history days (0 = do not retain)';

  @override
  String get answerHistoryNotRetained => 'Cloud answer history is not retained';

  @override
  String get coreQuotaExplanation => 'Calendar events, accounting entries, points entries and memories each have a separate limit.';

  @override
  String get coreQuotaWithoutPoints => 'Calendar events, accounting entries and memories each have a separate limit.';

  @override
  String get localImagesDeviceOnly => 'Device images use device storage; cloud image capacity is not included.';

  @override
  String get cloudSubmissionExplanation => 'Even when you use device storage, event and place submissions go to the cloud. Your cloud plan sets the limit, and only unexpired submissions count.';

  @override
  String get cloudPlanSubmissionQuotaExplanation => 'Events and places have separate submission limits. Only unexpired submissions count.';

  @override
  String get localFreeCloudSubmissionExplanation => 'If you have no other active cloud entitlement, the limits of the applicable free cloud plan apply.';

  @override
  String get activeEventSubmissions => 'Unexpired event submissions';

  @override
  String get activePlaceSubmissions => 'Unexpired place submissions';

  @override
  String get subscriptionConfigurationMissing => 'No applicable allowance is configured. Read only: adding, editing and deleting are unavailable. Contact the administrator.';

  @override
  String get recordInputInvalid => 'Enter a description and a value greater than zero.';

  @override
  String get recordTextInvalid => 'Invalid format. Use a description, + or -, and a non-zero value (up to 4 decimal places), e.g. Lunch-120; Salary+30000. No data was saved.';

  @override
  String get pointRecordTextInvalid => 'Invalid format. Use non-zero whole numbers, e.g. Exercise+10; Late-2. Check every entry; no data was saved.';

  @override
  String get localSubscriptionRequiredForChanges => 'Device plan inactive. You can only view or delete data. Subscribe and ask an administrator to activate it.';

  @override
  String get quotaNotLimited => 'No limit';

  @override
  String get subscriptionLocalPaidExpiryFallback => 'When your paid plan ends, you can still add or edit device data under an applicable free device plan.';

  @override
  String get subscriptionCurrentLocalInactive => 'Current storage: This device (no active Device plan)';

  @override
  String get subscriptionCurrentLocalPromotion => 'Current storage: This device (promotion access)';

  @override
  String get dataStorageLocalPromotionNoSubscription => 'Temporarily available during the promotion. Without an active Device plan, only viewing and deletion remain after it ends.';

  @override
  String get accountNoLongerAvailable => 'This account was deleted or the session has expired. Please sign in again.';

  @override
  String get accessDenied => 'Access denied';

  @override
  String get activityName => 'Activity name';

  @override
  String get add => 'Add';

  @override
  String get ageMax => 'Max Age';

  @override
  String get ageMin => 'Min. Age';

  @override
  String get ai => 'AI';

  @override
  String get alarmUpdateFailed => 'Could not update the reminder. Please try again later';

  @override
  String get alarmSettingsSavedDeviceNotUpdated => 'Reminder settings were saved, but notifications could not be updated on this device.';

  @override
  String get alarmDialogTitle => 'Event reminders';

  @override
  String get alarmNoReminder => 'No reminder';

  @override
  String get alarmRetryDeviceUpdate => 'Retry notifications';

  @override
  String get allCities => 'All cities';

  @override
  String get alreadyStarted => 'Already started';

  @override
  String get amountLabel => 'Value';

  @override
  String get answerExample => 'Answer example';

  @override
  String get answerHere => 'Answer here';

  @override
  String get answerOptions => 'Answer options';

  @override
  String get answerOptionsHint => 'Separate options with commas';

  @override
  String get appTitle => 'Life Pilot';

  @override
  String get askAdministrator => 'Ask the administrator';

  @override
  String get askAdministratorDescription => 'Open your email app and send a request. The administrator will reply after handling it.';

  @override
  String get back => 'Back';

  @override
  String get blocklyEditor => 'Blockly Editor';

  @override
  String get scratchToolbox => 'Block toolbox';

  @override
  String get scratchDraft => 'Command draft';

  @override
  String get scratchTryRun => 'Try run';

  @override
  String get scratchBackToBoard => 'Back to board';

  @override
  String get scratchClearDraft => 'Clear draft';

  @override
  String get scratchClearConfirmation => 'Clear the commands you’ve arranged? The board and score won’t change.';

  @override
  String get scratchPreparing => 'Preparing commands…';

  @override
  String get scratchRunning => 'Running…';

  @override
  String get scratchRunFailed => 'Couldn’t run the commands. Your draft is still here.';

  @override
  String get cancel => 'Cancel';

  @override
  String get cancelAlarm => 'Cancel alarm';

  @override
  String get captureScreen => 'Capture screen';

  @override
  String get categoryLabel => 'Category';

  @override
  String get check => 'Check';

  @override
  String get checkPath => 'Check the path';

  @override
  String get choosePhoto => 'Choose photo';

  @override
  String get clear => 'Clear';

  @override
  String get clickHereToSeeMore => 'See more...';

  @override
  String get close => 'Close';

  @override
  String get maximizeWindow => 'Maximize window';

  @override
  String get restoreWindow => 'Restore window';

  @override
  String get resizeWindow => 'Drag to resize the window';

  @override
  String get expandSection => 'Expand';

  @override
  String get collapseSection => 'Collapse';

  @override
  String get addAccountingDetail => 'Add accounting entry';

  @override
  String get addPointDetail => 'Add points entry';

  @override
  String get completeAndReview => 'Complete & review';

  @override
  String get confirm => 'Confirm';

  @override
  String get confirmDelete => 'Confirm delete?';

  @override
  String congratulationsScore(num score) {
    return 'Congratulations! Score: $score';
  }

  @override
  String get continueLabel => 'Continue';

  @override
  String continueLevel(int level) {
    return 'Continue level $level';
  }

  @override
  String get correctAnswer => 'Correct answer';

  @override
  String get gameAnswerCorrect => 'Correct!';

  @override
  String get gameAnswerIncorrect => 'Take another look';

  @override
  String gameAnswerSelected(String answer) {
    return 'Your answer: $answer';
  }

  @override
  String get coverPhotoOptional => 'Cover photo (optional)';

  @override
  String get create => 'Create';

  @override
  String get dataCleanupAction => 'Review and choose excess or all data';

  @override
  String get dataCleanupByDate => 'Clean up personal data by date';

  @override
  String get dataCleanupChooseModules => 'Choose modules to clean up';

  @override
  String get dataCleanupRemindersFailed => 'Some reminders could not be removed from this device.';

  @override
  String get ledgerCurrencySaveFailed => 'Could not change the account currency.';

  @override
  String get ledgerCurrencyRefreshFailed => 'Currency saved, but the account summary could not be refreshed.';

  @override
  String get ledgerIdentityRefreshFailed => 'Account saved, but the list could not be refreshed. Please retry loading it.';

  @override
  String get ledgerAccountCurrencyHistory => 'Changing the main currency does not convert amounts or change currencies on existing entries.';

  @override
  String get dataCleanupRefreshFailed => 'Data was deleted, but the affected views could not be refreshed.';

  @override
  String get ledgerAccountCreated => 'Account created';

  @override
  String get dataCleanupGameHistory => 'Game history';

  @override
  String get dataCleanupGameProgressWarning => 'Removing game history may affect level progress.';

  @override
  String get dataCleanupDateNothing => 'No data matches this date.';

  @override
  String get dataCleanupBeforeDate => 'Before (cutoff date)';

  @override
  String get dataCleanupPreviewFailed => 'Could not load the preview. No data was deleted.';

  @override
  String get dataCleanupRecordsRemoved => 'Records to remove';

  @override
  String get dataCleanupMonthlyRollups => 'Monthly totals to create or update';

  @override
  String get dataCleanupMonthlyRollupHint => 'For cleaned ledgers, only the monthly net per account and currency is kept.';

  @override
  String get dataCleanupCutoffExcluded => 'The cutoff day is not included.';

  @override
  String get dataCleanupIrreversible => 'Deletion cannot be undone.';

  @override
  String dataCleanupDateDone(int reclaimed, int monthly) {
    return 'Reduced $reclaimed records and kept or updated $monthly monthly totals.';
  }

  @override
  String get dataCleanupDateChanged => 'Data changed. Preview again before confirming.';

  @override
  String get dataCleanupDateUnavailable => 'Cloud date cleanup is not available yet.';

  @override
  String get dataCleanupAll => 'Clear all';

  @override
  String get dataCleanupAllConfirm => 'Delete all personal data in the selected storage? This cannot be undone.';

  @override
  String get dataCleanupConfirmTitle => 'Confirm deletion';

  @override
  String get dataCleanupExcess => 'Remove excess';

  @override
  String get dataCleanupExcessConfirm => 'Delete only records above the current allowance? This cannot be undone.';

  @override
  String get dataCleanupFailed => 'Data cleanup failed';

  @override
  String get dataCleanupNoOverage => 'No cloud data currently exceeds the allowance.';

  @override
  String get dataCleanupSuccess => 'Data cleanup completed';

  @override
  String get dataCleanupTargetEmail => 'User email (blank means yourself)';

  @override
  String get dataCleanupTitle => 'Data cleanup';

  @override
  String get dataClearLocalAction => 'Clear device data';

  @override
  String get dataClearLocalConfirm => 'This permanently deletes all personal data on this device and cannot be undone. You can then try switching to cloud storage. Continue?';

  @override
  String get dataClearLocalFailed => 'Could not clear device data. Try again later.';

  @override
  String get dataClearLocalSuccess => 'Device data cleared';

  @override
  String get dataClearLocalTitle => 'Clear device data';

  @override
  String get dataMoveToLocal => 'Move cloud data to this device';

  @override
  String get dataMoveToLocalConfirm => 'Cloud data will be copied and verified before it is removed from the cloud. It will then be visible only on this device, browser, and browser profile. It will not automatically appear elsewhere, and removing the app or clearing site data may permanently delete it. Continue?';

  @override
  String get dataMoveToLocalFailed => 'Some data could not be moved. Cloud originals were retained.';

  @override
  String get dataMoveToLocalSuccess => 'Cloud data was moved to this device.';

  @override
  String get dateClear => 'Date clear';

  @override
  String get days => 'days';

  @override
  String get delete => 'Delete';

  @override
  String get deleteError => 'Delete failed';

  @override
  String get ledgerRecordDeleted => 'Record deleted.';

  @override
  String deleteNumberedItem(int number, String name) {
    return 'Delete item $number, $name?';
  }

  @override
  String get deleteOk => '✅ Deletion completed';

  @override
  String get description => 'Description';

  @override
  String get discardChanges => 'Discard changes';

  @override
  String get dislike => 'Dislike';

  @override
  String get downloaded => '✅ Downloaded';

  @override
  String get edit => 'Edit';

  @override
  String get email => 'Email';

  @override
  String get emailAlreadyInUse => 'Email already in uUse.';

  @override
  String get emailNotConfirmed => 'Email not confirmed';

  @override
  String get emailRateLimitExceeded => 'Too many verification emails have been requested. Please try again later.';

  @override
  String get endDate => 'End date';

  @override
  String get endsToday => 'Already started, ends today';

  @override
  String get endTime => 'End time';

  @override
  String get englishRpgAdventureTitle => 'English RPG Adventure';

  @override
  String get enterAnswer => 'Enter your answer';

  @override
  String get excelColumnHeaderActivityName => 'Activity name_______________________';

  @override
  String get excelColumnHeaderAgeMax => 'Max Age';

  @override
  String get excelColumnHeaderAgeMin => 'Min. Age';

  @override
  String get excelColumnHeaderDescription => 'Description______';

  @override
  String get excelColumnHeaderEndDate => 'End Date__';

  @override
  String get excelColumnHeaderEndTime => 'End Time';

  @override
  String get excelColumnHeaderFee => 'Fee';

  @override
  String get excelColumnHeaderId => 'Activity id_______________________';

  @override
  String get excelColumnHeaderIsFree => 'Free ?';

  @override
  String get excelColumnHeaderIsOutdoor => 'Outdoor ?';

  @override
  String get excelColumnHeaderKeywords => 'Keywords_______________________';

  @override
  String get excelColumnHeaderMasterUrl => 'Activity url_______________________';

  @override
  String get excelColumnHeaderPriceMax => 'Max Price';

  @override
  String get excelColumnHeaderPriceMin => 'Min. Price';

  @override
  String get excelColumnHeaderSponsor => 'Sponsor';

  @override
  String get excelColumnHeaderStartDate => 'Start Date__';

  @override
  String get excelColumnHeaderStartTime => 'Start Time';

  @override
  String get externalLinkOpenFailed => 'Could not open the link. Please try again later';

  @override
  String get fee => 'Fee';

  @override
  String get free => 'Free';

  @override
  String get go => 'Go';

  @override
  String get calendarChooseMonth => 'Choose month and year';

  @override
  String get calendarPreviousYear => 'Previous year';

  @override
  String get calendarNextYear => 'Next year';

  @override
  String get calendarBrowsingMonth => 'Viewing';

  @override
  String get calendarThisMonth => 'This month';

  @override
  String get calendarBackToThisMonth => 'Back to this month';

  @override
  String get hint => 'Hint';

  @override
  String get indoor => 'Indoor';

  @override
  String get invalidEmail => 'Account format error';

  @override
  String get isFree => 'Free ?';

  @override
  String get isOutdoor => 'Outdoor ?';

  @override
  String get keywords => 'Keywords';

  @override
  String get like => 'Like';

  @override
  String get loading => 'Loading...';

  @override
  String get loadingSections => 'Loading sections...';

  @override
  String get manualEntry => 'Manual entry';

  @override
  String get masterUrl => 'Link';

  @override
  String get eventPlaceLink => 'Place & link';

  @override
  String get eventPlaceLinkAdd => 'Add place or link';

  @override
  String get eventPlaceLinkSet => 'Link added';

  @override
  String get eventPlaceLinkClearAddress => 'Clear address';

  @override
  String get eventPlaceLinkClearLink => 'Clear link';

  @override
  String get eventPlaceLinkUnrecognized => 'Link format not recognized. The original text is kept.';

  @override
  String get month => 'Month';

  @override
  String get moreActions => 'More';

  @override
  String get networkError => 'Unable to connect. Check your network and try again.';

  @override
  String get verifyingAccount => 'Verifying your account…';

  @override
  String get adminPricingDeleteCheckFailed => 'Unable to confirm whether this plan can be deleted. Please retry.';

  @override
  String get accountVerificationFailed => 'Unable to verify your account right now. Please retry.';

  @override
  String get subscriptionLoadFailed => 'Unable to load your plan details. Please retry.';

  @override
  String get next => 'Next';

  @override
  String nextFreeHour(String startTime, String endTime) {
    return 'No schedule today from $startTime to $endTime';
  }

  @override
  String get nextMonth => 'Next month';

  @override
  String get noData => 'No data';

  @override
  String get noEmailError => 'Please enter your email address.';

  @override
  String get noInfoAvailable => 'No information available.';

  @override
  String get noPipes => 'No pipes';

  @override
  String get notFilled => 'Not filled in yet';

  @override
  String get notSupportUpload => '⚠️ Not support upload';

  @override
  String ongoingUntil(String date) {
    return 'Ongoing until $date';
  }

  @override
  String get openChatGPT => 'Open ChatGPT';

  @override
  String get outdoor => 'Outdoor';

  @override
  String get parsing => 'Parsing';

  @override
  String get pay => 'Pay';

  @override
  String get postText => 'Post the full text';

  @override
  String get previous => 'Previous';

  @override
  String get previousMonth => 'Previous month';

  @override
  String priceEarningsRatio(String value) {
    return 'P/E: $value';
  }

  @override
  String get priceMax => 'Max Price';

  @override
  String get priceMin => 'Min. Price';

  @override
  String get publishedContentDeleteAdminOnly => 'Published content can only be deleted by an administrator. You can edit it; after saving, it returns to pending review.';

  @override
  String get previouslyPublishedContentDeleteAdminOnly => 'This content was previously published and can only be deleted by an administrator. You can still edit and resubmit it for review.';

  @override
  String get submissionPermissionDenied => 'This account does not currently have submission write access. Please contact the administrator to update the submission permissions.';

  @override
  String get publishedSubmission => 'Public';

  @override
  String get publishedSubmissionTooltip => 'This information is public and can be viewed by everyone.';

  @override
  String get registrationSuccessful => 'Registration successful.';

  @override
  String relativeStrengthIndex(String value) {
    return 'RSI: $value';
  }

  @override
  String get repeatOptions => 'Repeat times';

  @override
  String get repeatOptionsEvery => 'Every';

  @override
  String get repeatOptionsEveryDay => 'Every day';

  @override
  String get repeatOptionsEveryMonth => 'Every month';

  @override
  String get repeatOptionsEveryTwoMonths => 'Every two months';

  @override
  String get repeatOptionsEveryTwoWeeks => 'Every two weeks';

  @override
  String get repeatOptionsEveryWeek => 'Every week';

  @override
  String get repeatOptionsEveryYear => 'Every year';

  @override
  String get repeatOptionsOnce => 'Once';

  @override
  String get calendarRepeatSettings => 'Repeat schedule';

  @override
  String get calendarRepeatNone => 'Does not repeat';

  @override
  String get replacePhoto => 'Replace';

  @override
  String get requiredField => 'This field is required';

  @override
  String get restart => 'Restart';

  @override
  String get replayGameLevel => 'Replay this level';

  @override
  String get retry => 'Retry';

  @override
  String get review => 'Review';

  @override
  String get save => 'Save';

  @override
  String get scrambledWords => 'Words to rearrange';

  @override
  String get scrollThisArea => 'Scroll within this area';

  @override
  String get search => 'Search';

  @override
  String get searchKeywords => 'Keyword (comma separated)';

  @override
  String get recommendationEasySearchHint => 'Search by name or keyword';

  @override
  String get recommendationAnyDate => 'Any date';

  @override
  String get recommendationClearDiscovery => 'Clear all';

  @override
  String get recommendationSearchAndFilters => 'Search and filters';

  @override
  String get recommendationViewResults => 'View results';

  @override
  String get recommendationCollapseFilters => 'Hide filters';

  @override
  String get adjustSearchFilters => 'Adjust filters';

  @override
  String activeSearchFilterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters applied',
      one: '1 filter applied',
    );
    return '$_temp0';
  }

  @override
  String get recommendationMoreFilters => 'More filters';

  @override
  String get recommendationCitySearch => 'Search cities';

  @override
  String get applyEventCities => 'Apply: all cities';

  @override
  String applySelectedEventCities(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apply $count cities',
      one: 'Apply 1 city',
    );
    return '$_temp0';
  }

  @override
  String get eventCitiesSelectionHint => 'Select one or more cities. Apply to update the list.';

  @override
  String get recommendationNoMatchingCities => 'No matches in the currently loaded cities.';

  @override
  String get recommendationUnmarkedFilterHint => 'Listings with unmarked prices, venue types, or ages still appear. Check the original site before you go.';

  @override
  String get recommendationChooseAge => 'Ages';

  @override
  String get recommendationAnyAge => 'Any age';

  @override
  String recommendationAgeRange(int min, int max) {
    return 'Ages $min–$max';
  }

  @override
  String get recommendationAgeUnmarked => 'Age not listed';

  @override
  String get recommendationPriceUnmarked => 'Price not listed';

  @override
  String get recommendationVenueUnmarked => 'Indoor or outdoor not listed';

  @override
  String get recommendationLoadedNoMatches => 'No matches in the recommendations loaded so far. Load more or change your filters.';

  @override
  String get recommendationCustomDates => 'Choose dates';

  @override
  String get secondaryCategoryLabel => 'Subcategory';

  @override
  String get setAlarm => 'Set alarm';

  @override
  String get setAlarmCompleted => '✅ Set alarm completed';

  @override
  String get speak => 'Voice input';

  @override
  String get speakingText => 'Play audio';

  @override
  String get pressToPlayAudio => 'Press to play audio';

  @override
  String get gameInstructions => 'How to play';

  @override
  String get gameInstructionsGeneral => 'Follow the prompts to complete the question. Use the speaker to play audio. Tap the microphone to start speaking and tap again to finish. Drag movable blocks to their targets, then check or submit after answering.';

  @override
  String get gameInstructionsGrammar => 'Complete the sentence with the correct grammar.';

  @override
  String get gameInstructionsSentence => 'Put the words in the correct order.';

  @override
  String get gameInstructionsSpeaking => 'Say the phrase shown on the screen.';

  @override
  String get gameInstructionsTranslation => 'Choose the translation that matches the prompt.';

  @override
  String get gameInstructionsSocial => 'Choose the best response for the situation.';

  @override
  String get gameInstructionsWordSearch => 'Find the letters of the answer in order.';

  @override
  String get gameInstructionsPuzzleMap => 'Reassemble the map.';

  @override
  String get gameInstructionsMonomino => 'Guide the character to the goal with arrows.';

  @override
  String get gameInstructionsPolyomino => 'Connect the path with the blocks.';

  @override
  String get gameInstructionsScratch => 'Reach the treasure without hitting obstacles.';

  @override
  String get gameInstructionsScratchMaze => 'Guide the character through the maze to the treasure.';

  @override
  String get gameInstructionsMarioTranslation => 'Collect the words that complete the translation.';

  @override
  String get gameHelpGoal => 'Level goal';

  @override
  String get gameHelpControls => 'Controls';

  @override
  String get gameHelpTips => 'Tips';

  @override
  String get gameHelpChoose => 'Select an answer';

  @override
  String get gameHelpArrange => 'Drag the word tiles into order';

  @override
  String get gameHelpLetters => 'Tap the letters in order';

  @override
  String get gameHelpDifficulty => 'Select a difficulty';

  @override
  String get gameHelpDrag => 'Drag pieces into place';

  @override
  String get gameHelpRotate => 'Tap a block to rotate it';

  @override
  String get gameHelpBlocks => 'Connect command blocks in the editor';

  @override
  String get gameHelpRead => 'Use the speaker or a text control to listen.';

  @override
  String get gameHelpReadOnDevice => 'Use the available audio controls to listen on this device.';

  @override
  String get gameHelpNoDeviceVoice => 'No suitable voice is currently available on this device. There is no fallback to online audio.';

  @override
  String get gameHelpResetBoard => 'Use the replay button on the game screen to reset the board.';

  @override
  String get gameHelpRerunBlocks => 'Choose Try run again to run the commands from the beginning.';

  @override
  String get gameHelpMazeStep => 'Each direction block moves one cell. Connect blocks or use a repeat block to go farther.';

  @override
  String get gameHelpReplayAfterRound => 'Use Replay this level on the results screen.';

  @override
  String get checkOption => 'Check';

  @override
  String get startSpeaking => 'Tap to start speaking';

  @override
  String get finishSpeaking => 'Tap to finish';

  @override
  String get answerBeforeCheck => 'Answer before checking';

  @override
  String get selectAnswer => 'Select answer';

  @override
  String get dragItem => 'Drag';

  @override
  String get submitAnswer => 'Submit';

  @override
  String get difficulty => 'Difficulty';

  @override
  String get moveLeft => 'Move left';

  @override
  String get moveRight => 'Move right';

  @override
  String get jump => 'Jump';

  @override
  String get shoot => 'Shoot';

  @override
  String get speakingTitle => 'Speaking';

  @override
  String get speakUp => 'Speak up';

  @override
  String get sponsor => 'Sponsor';

  @override
  String get startDate => 'Start date';

  @override
  String startsInDays(int count) {
    return 'Starts in $count days';
  }

  @override
  String get startsToday => 'Starts today';

  @override
  String get startsTomorrow => 'Starts tomorrow';

  @override
  String get startTime => 'Start time';

  @override
  String get statusNotStarted => 'Not started';

  @override
  String get subUrl => 'Link';

  @override
  String get switchToList => 'Switch to list';

  @override
  String get toBeDetermined => 'To Be Determined';

  @override
  String get today => 'Today';

  @override
  String get todayLifeOverview => 'Today\'s Life Overview';

  @override
  String get toggleView => 'Toggle View';

  @override
  String get tooManyRequests => 'Too many requests. Please try again later.';

  @override
  String get totalAmount => 'Total Amount';

  @override
  String get twoOptionsRequired => 'Enter at least two answer options';

  @override
  String get unableToLoadDocument => 'Unable to load this document.';

  @override
  String get unknownError => 'Unknown error';

  @override
  String get unpublishedSubmission => 'Not public yet';

  @override
  String get unsavedChangesPrompt => 'Your changes have not been saved. Discard them?';

  @override
  String get eventDraftLeaveTitle => 'Unsaved changes';

  @override
  String get eventDraftLeaveHint => 'Discarding only removes this draft. It does not change the original record.';

  @override
  String get eventDraftKeepEditing => 'Keep editing';

  @override
  String get eventDraftDiscard => 'Discard changes';

  @override
  String get uploadExcel => 'Upload Csv';

  @override
  String get uploadFailed => '❌ Upload failed';

  @override
  String get uploadInProgress => '❌ The previous file upload is still in progress.';

  @override
  String get uploadSuccess => '✅ Upload successful';

  @override
  String get url => 'URL';

  @override
  String get weekDayFri => 'Fri';

  @override
  String get weekDayMon => 'Mon';

  @override
  String get weekDaySat => 'Sat';

  @override
  String get weekDaySun => 'Sun';

  @override
  String get weekDayThu => 'Thu';

  @override
  String get weekDayTue => 'Tue';

  @override
  String get weekDayWed => 'Wed';

  @override
  String get wordSearchTitle => 'Word Search';

  @override
  String get year => 'Year';

  @override
  String get accountSecurity => 'Account security';

  @override
  String get adminPasswordHelpBody => 'Hello, I cannot sign in to Life Pilot. Please help with my password change.\n\nPlease reply to this email after the request has been handled.';

  @override
  String adminPasswordHelpEmailUnavailable(String email) {
    return 'The email app could not be opened. Please email $email.';
  }

  @override
  String get adminPasswordHelpOpened => 'Your email app is open. Review the message and send it.';

  @override
  String get adminPasswordHelpSubject => 'Life Pilot password change request';

  @override
  String get adminPasswordResetDescription => 'Enter the requester\'s account email to create a temporary password. Reply to the user and ask them to change it immediately after signing in.';

  @override
  String get adminPasswordResetFailed => 'The temporary password could not be created. Try again later.';

  @override
  String get adminPasswordResetSend => 'Create temporary password';

  @override
  String get adminPasswordResetTitle => 'Help a user reset their password';

  @override
  String get adminPasswordResetUserEmail => 'User email';

  @override
  String get adminPasswordResetUserNotFound => 'No user was found for this email.';

  @override
  String get adminAccountCreateAccountType => 'Account type';

  @override
  String get adminAccountCreateAction => 'Approve and create';

  @override
  String get adminAccountCreateAlreadyExists => 'An account already exists for this email. Use password reset instead.';

  @override
  String get adminAccountCreateFailed => 'The account could not be created. Try again later.';

  @override
  String adminAccountCreateSuccessful(String email) {
    return 'Created $email. Send the temporary password to the user securely.';
  }

  @override
  String get personalAccountTitle => 'Personal account';

  @override
  String get registrationAdminApprovalTitle => 'Request an account';

  @override
  String get registrationAdminApprovalDescription => 'No password is needed to register. Enter your email address and submit your request. Once approved and your account is created, the administrator will reply with a temporary password.';

  @override
  String get registrationAdminApprovalAction => 'Email administrator';

  @override
  String get registrationAdminApprovalSubject => 'Life Pilot account request';

  @override
  String registrationAdminApprovalBody(String accountType) {
    return 'Account type: $accountType\n\nI have read and accepted the current Privacy Policy and Terms of Service. Please review this request, create the account, and reply to this address with the result.';
  }

  @override
  String get registrationAdminApprovalOpened => 'Email draft opened. Review and send it. Your account has not been created yet; wait for administrator approval.';

  @override
  String get adminTemporaryPasswordCopied => 'Temporary password copied.';

  @override
  String get adminTemporaryPasswordCopy => 'Copy temporary password';

  @override
  String adminTemporaryPasswordCreated(String email) {
    return 'A temporary password was created for $email.';
  }

  @override
  String get adminTemporaryPasswordInstruction => 'Copy and reply with it, then ask the user to change it in Account security immediately after signing in.';

  @override
  String get adminTemporaryPasswordLabel => 'Temporary password';

  @override
  String get changePassword => 'Change password';

  @override
  String get changePasswordFailed => 'Password update failed. Check your current password and try again.';

  @override
  String get changePasswordSuccessful => 'Your password has been updated.';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get currentPasswordIncorrect => 'The current password is incorrect.';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get login => '  Login  ';

  @override
  String get loginAnonymously => 'Guest Login';

  @override
  String get loginError => 'Login failed. Please try again.';

  @override
  String get loginRelated => 'loginRelated';

  @override
  String get logout => 'Logout';

  @override
  String get logoutConfirmation => 'Log out of the current account?';

  @override
  String get logoutError => 'Logout failed. Please try again.';

  @override
  String get moduleAuthorization => 'Access';

  @override
  String get moduleAuthorizationDescription => 'Choose the extra features available to a user. Home and the feature menu update together.';

  @override
  String get moduleAuthorizationLoadFailed => 'Could not load feature access. Check the account or try again.';

  @override
  String get moduleAuthorizationNoAccess => 'No extra features are enabled.';

  @override
  String get moduleAuthorizationNotDeployed => 'Feature access is not deployed. Run the authorization SQL in Supabase first.';

  @override
  String get moduleAuthorizationSaved => 'Feature access updated.';

  @override
  String get moduleAuthorizationSaveFailed => 'Feature access was not updated correctly. Search again and retry.';

  @override
  String get moduleAuthorizationSearchFirst => 'Enter and search for a user email first.';

  @override
  String get moduleAuthorizationUserNotFound => 'No user was found for that email address.';

  @override
  String get newPassword => 'New password';

  @override
  String get noPasswordError => 'Please enter your password.';

  @override
  String get noRecoverySession => 'The system cannot find a valid [verification credential], or the credential has expired.';

  @override
  String get password => 'Password';

  @override
  String get passwordDoesNotMeetPolicy => 'The new password does not meet the security requirements. Add letters, numbers, or symbols and try again.';

  @override
  String get passwordHelpDescription => 'If you forgot your password, email the administrator, who will reply after processing your request.';

  @override
  String get passwordHelpTitle => 'Administrator assistance';

  @override
  String get passwordMismatch => 'Passwords do not match.';

  @override
  String get passwordMustBeDifferent => 'The new password must be different from the current password.';

  @override
  String get passwordReauthenticationRequired => 'For security, reset your password through email verification first.';

  @override
  String get passwordRecoveryChoiceDescription => 'Reset it yourself using a verification email, or email the administrator for help.';

  @override
  String get passwordRecoveryChoiceTitle => 'Choose a reset method';

  @override
  String get passwordUpdateSuccessful => 'Password updated. Please sign in with your new password.';

  @override
  String get register => '  Register  ';

  @override
  String get registerError => 'Registration failed. Please try again.';

  @override
  String get registrationVerificationRequired => 'Registration successful. Please verify your email before signing in.';

  @override
  String get resetByEmailVerification => 'Reset by verification email';

  @override
  String get resetByEmailVerificationDescription => 'We will email you a secure link so you can set a new password.';

  @override
  String get resetPassword => 'Reset Password';

  @override
  String resetPasswordCooldown(int seconds) {
    return 'Retry in ${seconds}s';
  }

  @override
  String get resetPasswordEmail => 'Password reset email sent. Please check your inbox.';

  @override
  String get resetPasswordEmailNotFound => 'Account not found';

  @override
  String get resetPasswordError => 'Reset password failed. Please try again.';

  @override
  String get showPassword => 'Show password';

  @override
  String get updatePassword => 'Update Password';

  @override
  String get weakPassword => 'Password must be at least 8 characters.';

  @override
  String get wrongUserPassword => 'User or Password is wrong';

  @override
  String get dashboardLoadFailed => 'Could not load this information. Please try again later';

  @override
  String get dashboardUpdatingCard => 'Updating…';

  @override
  String get dashboardShowingPrevious => 'Update failed. Showing previous data.';

  @override
  String get dashboardSettingSaveFailed => 'Could not save the setting. Please try again later';

  @override
  String get dashboardAccountInUse => 'In use';

  @override
  String get dashboardAccountClearSelection => 'Clear default account';

  @override
  String get dashboardAccountClearHint => 'This only clears the home selection. No accounts or records are deleted.';

  @override
  String get dashboardAccountOneEntry => 'For this entry only';

  @override
  String get home => 'Home';

  @override
  String get homeInsightDiscover => 'Nothing planned today. Start with an event or place that interests you.';

  @override
  String get homeInsightReadyForReview => 'Today\'s schedule is connected to memories, money, and points for one-step review.';

  @override
  String homeInsightResolveConflicts(int count) {
    return '$count schedules overlap today or tomorrow. Consider adjusting your plan first.';
  }

  @override
  String homeInsightReviewOverdue(int count) {
    return '$count ended schedules still need review today. Do not let important tasks slip away.';
  }

  @override
  String get homeJourneyReviewHint => 'When completing a schedule, you can also update the items below.';

  @override
  String get language => 'Language';

  @override
  String get languageChinese => 'Chinese';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageJapanese => 'Japanese';

  @override
  String get languageKorean => 'Korean';

  @override
  String get pageRelated => 'pageRelated';

  @override
  String get pageSelectorTooltip => 'Function menu';

  @override
  String get settings => 'Settings';

  @override
  String get userMenuButton => 'User Menu';

  @override
  String get accountDeletionCloudOnly => 'Account deletion requests are available in cloud mode only. Switch the storage location to cloud before submitting a request.';

  @override
  String get adminPricingAccountingQuota => 'Accounting records';

  @override
  String get adminPricingAnswerDays => 'Answer history days';

  @override
  String get adminPricingCalendarQuota => 'Calendar records';

  @override
  String get adminPricingCreate => 'Create version';

  @override
  String get adminPricingCreated => 'New pricing version created; existing benefits are unchanged';

  @override
  String adminPricingCreateFailed(String error) {
    return 'Unable to save the pricing version: $error';
  }

  @override
  String adminPricingDeleteConfirmation(String name) {
    return 'Delete $name? This is only allowed when no subscription or entitlement uses it.';
  }

  @override
  String get adminPricingDeleted => 'Pricing version deleted.';

  @override
  String get adminPricingDeleteInUse => 'This version has been used and cannot be edited or deleted. Create a new version.';

  @override
  String get adminPricingPriceRule => 'Free plans cost 0; paid plans must cost more than 0.';

  @override
  String get adminPricingDeleteTitle => 'Delete pricing version';

  @override
  String get adminPricingEffectiveDate => 'Effective date';

  @override
  String get adminPricingGameQuota => 'Custom questions';

  @override
  String get adminPricingImageQuota => 'Images (MB)';

  @override
  String get adminPricingLocalZeroUnlimited => '0 means unlimited device core records and questions. Cloud submission limits are set separately.';

  @override
  String get adminPricingMemoryQuota => 'Memories';

  @override
  String get adminPricingPointQuota => 'Point records';

  @override
  String get adminPricingQuarterlyPrice => 'Quarterly price (TWD)';

  @override
  String get adminPricingRequired => 'Enter a version name and all numbers';

  @override
  String get adminPricingShareQuota => 'Calendar shares';

  @override
  String get adminPricingSubtitle => 'Applies to future payments and add-ons only';

  @override
  String get adminPricingTitle => 'Create user pricing version';

  @override
  String get adminPricingUpdate => 'Update version';

  @override
  String get adminPricingUpdated => 'User pricing version updated; existing subscription snapshots are unchanged';

  @override
  String get adminPricingVersionHint => 'Example: 2026-Q4';

  @override
  String get adminPricingVersionName => 'Version name';

  @override
  String get adminSubscriptionAddQuota => 'Add quota without replacing current benefits';

  @override
  String get adminSubscriptionAddQuotaHint => 'The new quota is added to unexpired quota';

  @override
  String get adminSubscriptionCloud => 'Cloud';

  @override
  String get adminSubscriptionDeleteAll => 'Delete all subscription and quota settings';

  @override
  String adminSubscriptionDeleteConfirmation(String email) {
    return 'Delete the subscription and quota settings for $email? The user\'s data will not be deleted.';
  }

  @override
  String get adminSubscriptionDeleted => 'Subscription and quota settings deleted.';

  @override
  String adminSubscriptionDeleteEntitlementConfirmation(String version) {
    return 'Delete only the $version allowance? Other allowances and user data will be kept.';
  }

  @override
  String get adminSubscriptionDeleteTitle => 'Delete subscription settings';

  @override
  String get adminSubscriptionEmail => 'User email';

  @override
  String get adminSubscriptionEmailOrAllHint => 'Enter an email for one user, or search while blank to list everyone.';

  @override
  String get adminSubscriptionAllUsers => 'All users: subscriptions and combined quotas';

  @override
  String adminSubscriptionActiveCount(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString active allowances';
  }

  @override
  String get adminSubscriptionEntitlementDeleted => 'This allowance was deleted. Other allowances were kept.';

  @override
  String get adminSubscriptionEntitlements => 'Created allowances';

  @override
  String get adminSubscriptionExpiry => 'Benefit expiry';

  @override
  String get adminSubscriptionExpiryMustBeFuture => 'The expiry must be later than now. For same-day expiry, choose tomorrow or later.';

  @override
  String get adminSubscriptionSimilarQuotaTitle => 'Active allowance already exists';

  @override
  String get adminSubscriptionSimilarQuotaMessage => 'This user already has an active allowance. Add another entitlement anyway?';

  @override
  String get adminSubscriptionAddQuotaConfirm => 'Add anyway';

  @override
  String get adminSubscriptionExtend => 'Extend';

  @override
  String get adminSubscriptionExtend90Days => 'Extend 90 days';

  @override
  String get adminSubscriptionExtended => 'Subscription extended by 90 days.';

  @override
  String adminSubscriptionExtendedDays(int days) {
    return 'Subscription extended by $days days.';
  }

  @override
  String get adminSubscriptionExtensionDays => 'Extension days';

  @override
  String get adminSubscriptionFree => 'Free';

  @override
  String get adminSubscriptionInactiveWarning => 'The account and cloud data are removed after 3 months without changes.';

  @override
  String get adminSubscriptionInvalidExtensionDays => 'Enter a number from 1 to 3650.';

  @override
  String get adminSubscriptionLoadedForEditing => 'The current subscription is ready to edit and save.';

  @override
  String get adminSubscriptionLocal => 'Local unlimited';

  @override
  String get adminSubscriptionLookupRequired => 'Search for the user first.';

  @override
  String get adminSubscriptionMultiplier => 'Quota multiplier';

  @override
  String get adminSubscriptionNoExpiry => 'The free plan has no expiry date';

  @override
  String get adminSubscriptionNoPricing => 'Create a pricing version first';

  @override
  String get adminSubscriptionNote => 'Note';

  @override
  String get adminSubscriptionNotFound => 'No subscription found';

  @override
  String get adminSubscriptionNotFoundCreate => 'You can create a new subscription for this user.';

  @override
  String get adminSubscriptionPaid => 'Paid';

  @override
  String get adminSubscriptionPlan => 'Plan';

  @override
  String get adminSubscriptionPricingVersion => 'Pricing version';

  @override
  String get adminSubscriptionSave => 'Save subscription';

  @override
  String get adminSubscriptionSaved => 'Subscription saved';

  @override
  String adminSubscriptionSaveFailed(String error) {
    return 'Save failed: $error';
  }

  @override
  String get adminSubscriptionStoragePlan => 'Storage plan';

  @override
  String get adminSubscriptionSubtitle => 'Apply the pricing and quota purchased';

  @override
  String adminSubscriptionTimes(int count) {
    return '$count×';
  }

  @override
  String get adminSubscriptionTitle => 'Manage subscription';

  @override
  String get adminSubscriptionUserNotFound => 'User account not found';

  @override
  String get adminVendorPricingCreated => 'Organizer pricing version created.';

  @override
  String get adminVendorPricingSubtitle => 'Future purchases use the latest effective version; existing entitlements keep their snapshot.';

  @override
  String get adminVendorPricingTitle => 'Create vendor pricing version';

  @override
  String get adminVendorPricingUpdated => 'Organizer pricing version updated.';

  @override
  String get adminVendorSubscriptionSaved => 'Organizer subscription saved.';

  @override
  String get adminVendorSubscriptionSubtitle => 'Assign a pricing version, allowance multiplier and expiry date to an organizer account.';

  @override
  String get adminVendorSubscriptionTitle => 'Manage organizer subscription';

  @override
  String get calendarInvitationQuotaExceeded => 'You have reached the calendar sharing limit. Please remove an existing share or upgrade your plan.';

  @override
  String get dataCleanupCloudExplanation => 'Review current cloud overages, then remove only the excess or all personal cloud data.';

  @override
  String get dataStorageCloud => 'Cloud';

  @override
  String get dataStorageCloudWarning => 'Cloud data is available across devices and is subject to your plan limits.';

  @override
  String get dataStorageLocal => 'This device';

  @override
  String get localAccessRequired => 'Device storage access has not been enabled for this account.';

  @override
  String get calendarHolidaysUnavailable => 'Some holiday information is unavailable.';

  @override
  String get calendarLoadingEvents => 'Loading this month’s events…';

  @override
  String calendarDayReading(String date) {
    return 'Loading events for $date…';
  }

  @override
  String calendarDayReadFailed(String date) {
    return 'Couldn’t load events for $date.';
  }

  @override
  String get calendarRefreshingEvents => 'Refreshing this month’s events…';

  @override
  String get calendarShowingPreviousEvents => 'Couldn’t refresh. Showing the last loaded events.';

  @override
  String get dataStorageLocalWarning => 'Local data is visible only on this device, browser, and browser profile. It will not automatically appear on another device, browser, or profile. Removing the app or clearing site or browser data may permanently delete it. It can be moved to the cloud when it fits your plan limits.';

  @override
  String get storageSettingsCurrentLocation => 'Current storage';

  @override
  String get storageSettingsTransfer => 'Move data';

  @override
  String get storageSettingsReconnectToTransfer => 'Signing in again while online lets you move your data between this device and the cloud.';

  @override
  String get storageSettingsTransferDescription => 'Moving data changes where it is stored. You’ll be asked to confirm first.';

  @override
  String get storageSettingsExportDescription => 'Export a copy without moving or deleting the original data.';

  @override
  String get storageExportScope => 'Included data';

  @override
  String get dataExportCalendar => 'Calendar';

  @override
  String get dataExportAccounting => 'Accounting accounts and entries';

  @override
  String get dataExportPoints => 'Points accounts and entries';

  @override
  String get storageExportEmpty => 'No data to export in this scope.';

  @override
  String get storageExportWorking => 'Exporting…';

  @override
  String get storageSettingsDeviceExportOnly => 'This screen exports data stored on this device only.';

  @override
  String get storageSettingsCleanupDescription => 'Cleanup removes data. Review the scope before confirming.';

  @override
  String get dataStorageTitle => 'Storage';

  @override
  String dataUploadQuotaExceeded(String resource, int used, int incoming, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat incomingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String incomingString = incomingNumberFormat.format(incoming);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return 'Upload cancelled: $resource currently uses $usedString cloud records; this upload adds $incomingString, but the plan limit is $quotaString.';
  }

  @override
  String get dataUploadToCloud => 'Upload local data to cloud (Admin)';

  @override
  String get dataUploadToCloudAction => 'Move local data to cloud';

  @override
  String get dataUploadToCloudConfirm => 'All local data will first be checked against your current plan limits. Local copies are deleted and cloud mode is enabled only after the entire upload is verified. If it exceeds a limit or fails, local mode remains active. Continue?';

  @override
  String get dataUploadToCloudFailed => 'The upload was cancelled. All local records remain on this device.';

  @override
  String get dataUploadToCloudSuccess => 'Local data was uploaded to the cloud.';

  @override
  String get quotaFreePeriodActive => 'Active now';

  @override
  String get quotaFreePeriodAutomaticHint => 'Limits are suspended only between the selected start and end times.';

  @override
  String get quotaFreePeriodClear => 'Clear setting';

  @override
  String get quotaFreePeriodClearConfirm => 'Remove the configured no-limit period? Normal plan limits will apply immediately.';

  @override
  String get quotaFreePeriodCleared => 'No-limit promotion removed.';

  @override
  String get quotaFreePeriodDescription => 'New cloud records do not count against plan limits during this period. Normal limits resume automatically afterward.';

  @override
  String get quotaFreePeriodDisabled => 'Disabled';

  @override
  String get quotaFreePeriodEdit => 'Edit period';

  @override
  String get quotaFreePeriodEmpty => 'No no-limit periods have been configured.';

  @override
  String get quotaFreePeriodEnabled => 'Enable this period';

  @override
  String get quotaFreePeriodEnd => 'Ends';

  @override
  String get quotaFreePeriodEnded => 'Ended';

  @override
  String get quotaFreePeriodInvalidRange => 'The end time must be later than the start time.';

  @override
  String get quotaFreePeriodName => 'Promotion name';

  @override
  String get quotaFreePeriodNew => 'Create a period';

  @override
  String get quotaFreePeriodSaved => 'No-limit promotion saved.';

  @override
  String get quotaFreePeriodSaveFailed => 'Could not save the no-limit promotion.';

  @override
  String get quotaFreePeriodScheduled => 'Scheduled';

  @override
  String get quotaFreePeriodStart => 'Starts';

  @override
  String get quotaFreePeriodTitle => 'No-limit promotion';

  @override
  String get quotaFreePeriodTargetAccounts => 'Eligible accounts';

  @override
  String get quotaFreePeriodTargetAccountsHint => 'Enter multiple emails separated by commas or new lines. Leave blank for all regular users.';

  @override
  String get quotaFreePeriodAllUsers => 'Applies to all regular users';

  @override
  String quotaFreePeriodSelectedUsers(int count) {
    return 'Only $count selected accounts';
  }

  @override
  String get quotaFreePeriodUserBanner => 'New records are unlimited during this promotion, and you can switch freely between cloud and this device. Your regular plan limits return afterward.';

  @override
  String get quotaFreePeriodUserBannerShort => 'New records are unlimited during this promotion.';

  @override
  String get quotaFreePeriodDetailsHint => 'View details';

  @override
  String quotaFreePeriodEndsOn(String date) {
    return 'The promotion ends on $date.';
  }

  @override
  String get quotaFreePeriodEndingToday => 'This promotion ends today.';

  @override
  String quotaFreePeriodEndingInDays(int days) {
    return 'This promotion ends in $days days.';
  }

  @override
  String get quotaFreePeriodReminderDays => 'Remind before ending (days, optional)';

  @override
  String get quotaFreePeriodReminderDaysHint => 'Leave blank to show only the standard promotion message through the final day.';

  @override
  String get quotaFreePeriodReminderDaysInvalid => 'Enter 1–365 reminder days, or leave it blank.';

  @override
  String quotaFreePeriodReminderSummary(int days) {
    return 'Notify users $days days before ending';
  }

  @override
  String get quotaFreePeriodUnnamed => 'Unnamed promotion';

  @override
  String get recordCategoryAllowance => 'Allowance';

  @override
  String get subscriptionActualQuotaTitle => 'Your current version and usage';

  @override
  String subscriptionCloudVersionName(String version) {
    return 'Cloud $version';
  }

  @override
  String get subscriptionCommonFeatures => 'Included with both plans';

  @override
  String get subscriptionCommonFeaturesDetail => 'Calendar, accounting, points, recommended events and attractions, and the administrator question bank. Local-device data remains unlimited. Stocks and Business Plan are administrator-only.';

  @override
  String get subscriptionCurrentAdmin => 'Current access: Administrator (unlimited)';

  @override
  String get subscriptionCurrentCloudPlus => 'Current: Cloud Plus';

  @override
  String get subscriptionCurrentFree => 'Current plan: Cloud Free';

  @override
  String get subscriptionCurrentLocalPlus => 'Current: Local Plus';

  @override
  String get subscriptionDeleteRecordHint => 'Deleting this record will also recalculate today and total values.';

  @override
  String subscriptionDowngradeWarning(String date) {
    return 'Your cloud data exceeds the free allowance. Remove or move the excess by $date.';
  }

  @override
  String subscriptionExpiringSoon(int days) {
    return 'Subscription expires within $days days';
  }

  @override
  String subscriptionPartialExpiringSoon(int days) {
    return 'Some subscriptions expire within $days days';
  }

  @override
  String get subscriptionPartialExpiryImpact => 'Other subscriptions remain active. Your cumulative quota after expiry is shown below.';

  @override
  String get subscriptionExpiringCloudImpact => 'After expiry, your remaining active cloud quota applies, or the free quota if no paid quota remains. Excess data is subject to cleanup after the grace period.';

  @override
  String get subscriptionExpiringLocalImpact => 'Without renewal, an applicable free device plan still lets you add or edit data. Otherwise, you can only view or delete device data.';

  @override
  String get subscriptionLocalNoCalendarSharing => 'Calendar sharing is only available in cloud storage mode.';

  @override
  String get subscriptionQuotaScheduleTitle => 'Quota changes at expiry';

  @override
  String subscriptionQuotaAfterExpiry(String date) {
    return 'Available quota after $date';
  }

  @override
  String get subscriptionEffectiveDate => 'Effective date';

  @override
  String get subscriptionFreeName => 'Cloud Free';

  @override
  String get subscriptionFreePrice => 'Free';

  @override
  String get subscriptionImagePlusOnly => 'Photo uploads are available with Plus.';

  @override
  String get subscriptionImageStorage => 'Photo storage';

  @override
  String get subscriptionInactiveAccountWarning => 'Free accounts have no expiry date. If no data is added or changed for 3 months, the account and its cloud data will be automatically removed.';

  @override
  String get subscriptionLatestLocalVersionTitle => 'Local Plus version for the next payment';

  @override
  String get subscriptionLocalAnswerHistory => 'No limit on answer history stored on this device';

  @override
  String get subscriptionLocalPaidFeature => 'While subscribed, records and photos on this device have no limit; data does not automatically appear on other devices';

  @override
  String get subscriptionCloudSubmissionUsage => 'Cloud submission usage';

  @override
  String get subscriptionLocalPaidName => 'Device Plus';

  @override
  String subscriptionLocalUsage(int used) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);

    return 'Stored on this device: $usedString / No limit';
  }

  @override
  String subscriptionLocalVersionName(String version) {
    return 'Device $version';
  }

  @override
  String subscriptionNextCloudVersionName(String version) {
    return 'Next payment: Cloud $version';
  }

  @override
  String get subscriptionNextCloudVersionTitle => 'Cloud version for the next payment';

  @override
  String subscriptionNextLocalVersionName(String version) {
    return 'Next payment: Device $version';
  }

  @override
  String get subscriptionNextVersionTitle => 'Latest version for your next payment';

  @override
  String subscriptionOverageItem(String resource, int used, int quota, int excess) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat excessNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String excessString = excessNumberFormat.format(excess);

    return '$resource: $usedString/$quotaString (over by $excessString)';
  }

  @override
  String get subscriptionPlansTitle => 'Plans and subscription';

  @override
  String get subscriptionPlusName => 'Cloud Plus';

  @override
  String get subscriptionPlusPersonalRecords => '300 cloud records each for calendar, accounting, points, and memories';

  @override
  String get subscriptionPlusPrice => 'From NT\$129 / quarter';

  @override
  String get subscriptionPricingVersion => 'Current version';

  @override
  String get subscriptionPurchaseComingSoon => 'In-app subscription coming soon';

  @override
  String get subscriptionPurchaseExplanation => 'Plus cannot be purchased yet. Once store billing is available, this page will show the official price, renewal terms, purchase, restore, and subscription management actions.';

  @override
  String get subscriptionQuarterlyPayment => 'Quarterly payment';

  @override
  String get subscriptionQuotaMultiplier => 'Quota multiplier';

  @override
  String get subscriptionQuotaReached => 'This plan has reached its limit. Delete older data before adding more, or upgrade to Plus.';

  @override
  String subscriptionQuotaReachedDetail(int used, int quota, int remaining) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);
    final intl.NumberFormat remainingNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String remainingString = remainingNumberFormat.format(remaining);

    return 'Cloud limit reached: $usedString of $quotaString records are in use, so $remainingString more can be added. Delete an older record, switch to this device, or upgrade to Plus.';
  }

  @override
  String get subscriptionRenewalRequired => 'Changes were rejected. Refresh your quota; if the issue persists, contact an administrator.';

  @override
  String subscriptionUsage(int used, int quota) {
    final intl.NumberFormat usedNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String usedString = usedNumberFormat.format(used);
    final intl.NumberFormat quotaNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String quotaString = quotaNumberFormat.format(quota);

    return 'Used $usedString / $quotaString';
  }

  @override
  String subscriptionValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String subscriptionVersionOffer(String version, String date, int price) {
    return '$version · Effective $date · NT\$$price per quarter';
  }

  @override
  String get vendorContentQuotaReached => 'The active-listing allowance is full. Remove an active listing or upgrade the organizer plan.';

  @override
  String get vendorImageQuotaReached => 'The organizer image allowance is full. Remove images or upgrade the organizer plan.';

  @override
  String vendorPlanActivityQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Up to $countString unexpired event submissions';
  }

  @override
  String vendorPlanAttractionQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Up to $countString unexpired place submissions';
  }

  @override
  String vendorPlanImageQuota(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString MB image storage';
  }

  @override
  String get vendorPricingActiveOnlyNote => 'Listing allowances count content that has not ended. Expired content does not occupy an active-listing allowance.';

  @override
  String get vendorPricingDescription => 'Start free, then expand the number of public listings and the reporting period as your organization grows.';

  @override
  String get vendorPricingTitle => 'Organizer plans';

  @override
  String get vendorQuotaFullHint => 'An allowance is full. Upgrade or remove an active listing before adding more.';

  @override
  String get vendorQuotaNearFullHint => 'An allowance is almost full. Review the available plans before your next submission.';

  @override
  String vendorQuotaRemaining(int count, String suffix) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString$suffix remaining';
  }

  @override
  String get weatherClouds => 'Cloudy';

  @override
  String get addToSchedule => 'Add to schedule';

  @override
  String get addToCalendarHint => 'Add to calendar';

  @override
  String get addToMemoryHint => 'Add to memories';

  @override
  String get copyContent => 'Copy content';

  @override
  String get copyContentHint => 'This creates an independent record and leaves the original unchanged.';

  @override
  String get copyToPage => 'Copy to';

  @override
  String get copyCalendarDestinationHint => 'Add a new event to your calendar.';

  @override
  String get copyMemoryDestinationHint => 'Save a new memory.';

  @override
  String get copyRefreshPending => 'The view could not be refreshed.';

  @override
  String get addSchedule => 'Add schedule';

  @override
  String get calendarCancelAllShares => 'Stop sharing all events';

  @override
  String get calendarCancelSingleShare => 'Stop sharing this event';

  @override
  String get calendarInvitationAccept => 'Accept';

  @override
  String get calendarInvitationAccepted => 'Accepted';

  @override
  String get calendarInvitationAccountNotFound => 'That account could not be found.';

  @override
  String get calendarInvitationDecline => 'Decline';

  @override
  String get calendarInvitationDeclined => 'Declined';

  @override
  String get calendarInvitationDuplicate => 'These events are already shared with this account.';

  @override
  String get calendarInvitationEventUnavailable => 'The selected event no longer exists or cannot be shared. Refresh and select it again.';

  @override
  String get calendarInvitationFailed => 'Calendar invitation could not be updated.';

  @override
  String calendarInvitationFailedWithReason(String reason) {
    return 'Calendar invitation could not be updated: $reason';
  }

  @override
  String get calendarInvitationPending => 'Pending';

  @override
  String get calendarInvitationRevoked => 'Revoked';

  @override
  String get calendarInvitationSelfInvite => 'You cannot invite your own account.';

  @override
  String get calendarInvitationSent => 'Invitation sent.';

  @override
  String get calendarInvitationStateChanged => 'The invitation status changed. Refresh and try again.';

  @override
  String get calendarWholeShare => 'Entire calendar (edit and delete)';

  @override
  String get calendarWholeShareDescription => 'After accepting, the invitee can view, edit, and delete your existing and future events. Deletions affect the original events. You can revoke access.';

  @override
  String get calendarSelectedReadOnly => 'Share selected events with view-only access.';

  @override
  String get calendarInvite => 'Invite viewers';

  @override
  String get calendarSendShare => 'Send share';

  @override
  String get calendarInviteHint => 'Enter account emails, separated by commas or new lines';

  @override
  String get calendarDayEmpty => 'No events on this day.';

  @override
  String get calendarNoShareableEvents => 'There are no events available to share.';

  @override
  String get calendarNoSharedEvents => 'No events are currently shared.';

  @override
  String get calendarReceivedInvitations => 'Received invitations';

  @override
  String get calendarSearchEmail => 'Email';

  @override
  String get calendarSearchEvent => 'Event';

  @override
  String get calendarSelectEventRequired => 'Select at least one event to share.';

  @override
  String get calendarSentInvitations => 'Sent invitations';

  @override
  String get calendarShareAllEvents => 'Share all events';

  @override
  String calendarSharedBy(String account) {
    return 'Shared by $account';
  }

  @override
  String get calendarSharedReadOnly => 'Shared calendar · Read only';

  @override
  String get calendarShareEvents => 'Choose events to share';

  @override
  String get calendarSharing => 'Calendar sharing';

  @override
  String get calendarSharingUpdated => 'Calendar sharing updated.';

  @override
  String get calendarStopReceiving => 'Stop viewing';

  @override
  String get pagCalendar => 'pagCalendar';

  @override
  String get reminderOptions => 'Reminder time';

  @override
  String get reminderOptions15MinutesBefore => '15 minutes before';

  @override
  String get reminderOptions30MinutesBefore => '30 minutes before';

  @override
  String get reminderOptionsDefaultDayBefore8am => '1 day before 8 am';

  @override
  String get reminderOptionsDefaultSameDay8am => 'Sam day 8 am';

  @override
  String get reminderOptionsOneHourBefore => '1 hour before';

  @override
  String get reminderOptionsOneMonthBefore => '1 month before';

  @override
  String get reminderOptionsOneWeekBefore => '1 week before';

  @override
  String get reminderOptionsTwoDaysBefore => '2 days before';

  @override
  String get reminderOptionsTwoWeeksBefore => '2 weeks before';

  @override
  String get scheduleAlreadyStarted => 'Schedule already started';

  @override
  String get scheduleAwaitingReview => 'Schedule awaiting review';

  @override
  String scheduleConflictBeforeSave(int count, String details) {
    return 'This time overlaps with $count unfinished schedule items:\n$details\nSave anyway?';
  }

  @override
  String get calendarConflictTitle => 'Schedule conflict';

  @override
  String get calendarConflictDraft => 'This event';

  @override
  String get calendarConflictExisting => 'Existing event';

  @override
  String get calendarConflictOverlap => 'Overlap';

  @override
  String get calendarConflictBackToEdit => 'Back to editing';

  @override
  String get calendarConflictSaveAnyway => 'Save anyway';

  @override
  String get calendarConflictReadFailed => 'Could not check for conflicts. Nothing was saved.';

  @override
  String scheduleConflictCount(int count) {
    return '$count schedule time conflicts today and tomorrow';
  }

  @override
  String scheduleConflictToday(int count) {
    return 'Today has $count schedule time conflicts';
  }

  @override
  String scheduleConflictTomorrow(int count) {
    return 'Tomorrow has $count schedule time conflicts';
  }

  @override
  String get scheduleDuplicateConfirmation => 'This item is already in your calendar. Add it again?';

  @override
  String get scheduleNeedsReview => 'This schedule has ended. Check whether it is complete.';

  @override
  String scheduleNeedsReviewCount(int count) {
    return '$count schedules need review';
  }

  @override
  String scheduleStartsInHours(int count) {
    return 'Starts in $count hr';
  }

  @override
  String scheduleStartsInMinutes(int count) {
    return 'Starts in $count min';
  }

  @override
  String get todaySchedule => 'Today\'s schedule';

  @override
  String tomorrowScheduleCount(int count) {
    return 'Tomorrow: $count schedules';
  }

  @override
  String get upcomingSchedule => 'Upcoming Schedule';

  @override
  String viewRemainingSchedules(int count) {
    return 'View $count more schedules';
  }

  @override
  String get attractionAddEdit => 'Add/Edit attraction';

  @override
  String get completeEventMessage => 'Once completed, this trip will disappear from today\'s list.';

  @override
  String get completeEventTitle => 'Complete the schedule';

  @override
  String get eventCompletionOnly => 'Complete only the schedule';

  @override
  String get eventCompletionOptional => 'Optional records';

  @override
  String get eventCompletionReview => 'Records to add';

  @override
  String get eventCompletionNoAccount => 'No account selected. You can still complete the schedule.';

  @override
  String get eventCompletionEnterAmount => 'Enter a value greater than zero';

  @override
  String get eventCompletionRetryReminder => 'Retry reminder';

  @override
  String get eventAdd => 'Add';

  @override
  String get eventAddEdit => 'Add/Edit';

  @override
  String get eventAddOk => '✅ Event added';

  @override
  String get eventAddSub => 'Add detailed activities';

  @override
  String get calendarSubEvents => 'Sub-events';

  @override
  String get calendarAddSubEvent => 'Add sub-event';

  @override
  String get calendarUntitledSubEvent => 'Untitled sub-event';

  @override
  String get calendarRemoveSubEvent => 'Remove sub-event';

  @override
  String get eventAlreadyExists => 'This event already exists';

  @override
  String get eventCompleted => 'Schedule completed';

  @override
  String get eventCompletionNotConfirmed => 'Schedule completion could not be confirmed. Check the calendar before trying again.';

  @override
  String get eventCompletionAccountsChanged => 'A preferred account changed or is being updated. Check the selected accounts before adding any remaining records.';

  @override
  String get eventCompletionRolledBack => 'The schedule and selected records were not saved.';

  @override
  String eventCompletionUnconfirmed(String items) {
    return 'Not confirmed: $items';
  }

  @override
  String get eventCompletionCheckBeforeAdding => 'Check for a matching record before adding anything again.';

  @override
  String get eventCompletionMemoryKept => 'A memory already exists and was left unchanged.';

  @override
  String get eventCompletionAlreadyDone => 'This schedule was already completed. No related records were added.';

  @override
  String get eventCompletionNotFound => 'This schedule is no longer available. No related records were added.';

  @override
  String get calendarCompletionReminderNotUpdated => 'Schedule saved, but this device’s reminder could not be updated.';

  @override
  String eventCompletedWithRecords(String items) {
    return 'Schedule completed: $items';
  }

  @override
  String get eventDelete => 'Delete event';

  @override
  String get eventExpense => 'Expense';

  @override
  String get eventIncome => 'Income';

  @override
  String get eventRefresh => 'Update recommended events';

  @override
  String get eventRefreshFailed => 'Could not update recommended events. Try again later.';

  @override
  String eventRefreshFailedSummary(int successful, int attempted, int failed) {
    return 'Update not completed: $successful/$attempted sources succeeded; $failed failed. Please try again later.';
  }

  @override
  String get eventRefreshRunning => 'Recommended events are being updated. Please check again later.';

  @override
  String get eventRefreshSucceeded => 'Recommended events updated.';

  @override
  String eventRefreshSucceededSummary(int successful, int attempted, int failed) {
    return 'Update completed: $successful/$attempted sources succeeded; $failed failed.';
  }

  @override
  String get eventSaved => '✅ Event saved';

  @override
  String get eventSaveError => 'Activity name cannot be empty';

  @override
  String get eventSaveFailed => 'Could not save the event. Please try again later';

  @override
  String eventSessionCount(int count) {
    return '$count sessions';
  }

  @override
  String get editorSaved => 'Saved.';

  @override
  String get editorSavedOutsideFilter => 'Saved. This entry does not match the current filters.';

  @override
  String get editorSavedRefreshFailed => 'The list could not be refreshed.';

  @override
  String get calendarEditorAdvanced => 'Advanced options';

  @override
  String get eventSub => 'Detailed activities';

  @override
  String get findRecommendedEvent => 'Find an event';

  @override
  String get findRecommendedPlace => 'Find a place';

  @override
  String multiDayEvent(int count) {
    return '$count consecutive days';
  }

  @override
  String get noEventsToUpload => '❌ No events to upload';

  @override
  String get pageRecommendEvent => 'pageRecommendEvent';

  @override
  String get personalEvent => 'Personal';

  @override
  String get recommendEvent => 'Event';

  @override
  String get recommendEventZero => 'No event';

  @override
  String get recommendPlaces => 'Attractions';

  @override
  String get recommendPlacesZero => 'No recommended places at the moment';

  @override
  String get vendorActiveActivities => 'Active activities';

  @override
  String get vendorActiveAttractions => 'Active attractions';

  @override
  String vendorActivityAttractionMix(int activities, int attractions) {
    return '$activities active activities · $attractions active attractions';
  }

  @override
  String get vendorActivityLabel => 'Activity';

  @override
  String get vendorAllActivities => 'All submissions';

  @override
  String get vendorAllShort => 'All';

  @override
  String get vendorAnalyticsCardClicks => 'Navigation clicks';

  @override
  String get vendorAnalyticsDays => 'Analytics days (0 = none)';

  @override
  String vendorAnalyticsDescription(int days) {
    return 'Interactions with your activities and attractions during the latest $days days.';
  }

  @override
  String get vendorAnalyticsDislikes => 'Dislikes';

  @override
  String get vendorAnalyticsEmpty => 'Performance data appears after people discover and interact with your public content.';

  @override
  String get vendorAnalyticsLikes => 'Likes';

  @override
  String get vendorAnalyticsPageViews => 'Page views';

  @override
  String get vendorAnalyticsRegistrationClicks => 'Registration clicks';

  @override
  String get vendorAnalyticsSaves => 'Saves';

  @override
  String get vendorAnalyticsTitle => 'Performance analytics';

  @override
  String get vendorAttractionLabel => 'Attraction';

  @override
  String get vendorAttractionSubmissionGuideTitle => 'Help people discover your attraction';

  @override
  String get vendorClickThroughRate => 'View-to-click';

  @override
  String get vendorContentMixTitle => 'Content overview';

  @override
  String get vendorCreateAccountAction => 'Create an organizer account';

  @override
  String get vendorRecruitmentHeadline => 'Put your event on attendees’ calendars';

  @override
  String get vendorRecruitmentBenefit => 'Attendees can save it, plan their day and register on your site. Keep your existing registration system.';

  @override
  String get vendorRecruitmentReview => 'Submitting for review does not publish your event. Review checks completeness; it does not grant permission to use materials.';

  @override
  String get vendorRecruitmentAfterApproval => 'Once your account is approved, sign in and visit the Submission Center to add your first event.';

  @override
  String get vendorListingExampleAction => 'Preview a sample listing';

  @override
  String get vendorExampleActivity => 'Sample event · Weekend Makers’ Market';

  @override
  String get vendorExampleNotice => 'This sample requires no sign-in. It won’t save anything, change your calendar or open a registration site.';

  @override
  String get vendorExampleSave => 'Save the event';

  @override
  String get vendorExampleSaveHint => 'Keep an event you’re interested in for later.';

  @override
  String get vendorExampleCalendarHint => 'Put the event’s date and time on your own calendar.';

  @override
  String get vendorExampleOriginalSite => 'Register on the organizer’s site';

  @override
  String get vendorExampleOriginalSiteHint => 'Use the organizer’s link to register on their site.';

  @override
  String get vendorOpenSubmissionCenter => 'Go to the Submission Center';

  @override
  String get vendorCreateAccountDescription => 'Create an account so people can add your activities and attractions to their calendar, navigate, save them and follow your external registration link. You can keep details current and measure engagement.';

  @override
  String get vendorCreateAccountTitle => 'Organizing an event?';

  @override
  String get vendorDashboardLoadFailed => 'Organizer information could not be loaded.';

  @override
  String get vendorDashboardSubtitle => 'Manage submissions and review, then improve content using views, saves, navigation and external registration-link clicks.';

  @override
  String get vendorDashboardTitle => 'Organizer workspace';

  @override
  String get vendorManageActivities => 'Manage activities';

  @override
  String get vendorManageAttractions => 'Manage attractions';

  @override
  String get vendorMineShort => 'Mine';

  @override
  String get vendorMySubmissions => 'My submissions';

  @override
  String get vendorNextStepClickMessage => 'Strengthen the opening description, highlights and image so planners know why to open it.';

  @override
  String get vendorNextStepClickTitle => 'Turn views into interest';

  @override
  String get vendorNextStepExposureMessage => 'A clear title, cover image and city help people discover and understand your listing.';

  @override
  String get vendorNextStepExposureTitle => 'Make the first impression count';

  @override
  String get vendorNextStepFirstMessage => 'Start with one complete activity: add an accurate date, place, image and registration link.';

  @override
  String get vendorNextStepFirstTitle => 'Publish your first listing';

  @override
  String get vendorNextStepGrowingMessage => 'Keep dates and availability current, then use the conversion rates to improve the next listing.';

  @override
  String get vendorNextStepGrowingTitle => 'Your content is creating action';

  @override
  String get vendorNextStepRegistrationMessage => 'Check that the registration URL and call to action are clear and still available.';

  @override
  String get vendorNextStepRegistrationTitle => 'Make registration easier';

  @override
  String get vendorNextStepReviewMessage => 'You can track the result here. Once approved, everyone can discover it while planning.';

  @override
  String get vendorNextStepReviewTitle => 'Your submission is being reviewed';

  @override
  String vendorPendingReviewCount(int count) {
    return '$count submissions awaiting review';
  }

  @override
  String get vendorPendingReviewHint => 'Review status is kept here. Published listings become visible to everyone.';

  @override
  String vendorPositiveActions(int count) {
    return '$count saves and likes';
  }

  @override
  String vendorPublishedPendingMix(int published, int pending) {
    return '$published public · $pending awaiting review';
  }

  @override
  String get vendorQualityCity => 'City';

  @override
  String get vendorQualityDate => 'Date';

  @override
  String get vendorQualityDescription => 'Description';

  @override
  String get vendorQualityLink => 'Registration link';

  @override
  String get vendorQualityLocation => 'Place';

  @override
  String get vendorQualityName => 'Title';

  @override
  String vendorQualityProgress(int count, int total) {
    return 'Submission completeness: $count of $total';
  }

  @override
  String vendorQuarterlyPrice(int price) {
    final intl.NumberFormat priceNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String priceString = priceNumberFormat.format(price);

    return 'NT\$$priceString / quarter';
  }

  @override
  String get vendorRecentSubmissionsEmpty => 'No submissions yet. Add your first activity or attraction.';

  @override
  String get vendorRecentSubmissionsTitle => 'Recent submissions';

  @override
  String get vendorRegistrationAnalytics => 'Track views, saves, navigation and external registration clicks';

  @override
  String get vendorRegistrationDescription => 'More than a listing: people can add your activities and attractions to their calendar, navigate and save them, then follow your link to an external registration page.';

  @override
  String get vendorRegistrationFreeStart => 'Start with the free organizer plan';

  @override
  String get vendorRegistrationRate => 'Click-to-registration';

  @override
  String get vendorRegistrationTitle => 'Organizer account';

  @override
  String get vendorSubmissionBenefitManage => 'Manage your own information';

  @override
  String get vendorSubmissionBenefitReach => 'Join people’s planning flow';

  @override
  String get vendorSubmissionBenefitReview => 'Clear review status';

  @override
  String get vendorSubmissionDescription => 'Publish activities and attractions where people plan their time. Keep ownership and update your listing after review.';

  @override
  String get vendorSubmissionGuideDescription => 'Add an accurate date, place, organizer and registration link. Your submission becomes public after review; later edits return it for review.';

  @override
  String get vendorSubmissionGuideTitle => 'Help people discover your activity';

  @override
  String get vendorSubmissionTitle => 'Submission center';

  @override
  String get vendorSubmitActivity => 'Submit activity';

  @override
  String get vendorSubmitAttraction => 'Submit attraction';

  @override
  String get vendorSubmitShort => 'Submit';

  @override
  String get vendorUntitledSubmission => 'Untitled submission';

  @override
  String viewRemainingRecommendations(int count) {
    return 'View $count more recommendations';
  }

  @override
  String get weekendEvent => 'Weekend event';

  @override
  String get city => 'City';

  @override
  String get country => 'Country';

  @override
  String get countryAustralia => 'Australia';

  @override
  String get countryCanada => 'Canada';

  @override
  String get countryChina => 'China';

  @override
  String get countryFrance => 'France';

  @override
  String get countryGermany => 'Germany';

  @override
  String get countryHongKong => 'Hong Kong';

  @override
  String get countryIndia => 'India';

  @override
  String get countryIndonesia => 'Indonesia';

  @override
  String get countryItaly => 'Italy';

  @override
  String get countryJapan => 'Japan';

  @override
  String get countryMacau => 'Macau';

  @override
  String get countryMalaysia => 'Malaysia';

  @override
  String get countryNetherlands => 'Netherlands';

  @override
  String get countryNewZealand => 'New Zealand';

  @override
  String get countryPhilippines => 'Philippines';

  @override
  String get countrySingapore => 'Singapore';

  @override
  String get countrySouthKorea => 'South Korea';

  @override
  String get countrySpain => 'Spain';

  @override
  String get countrySwitzerland => 'Switzerland';

  @override
  String get countryTaiwan => 'Taiwan';

  @override
  String get countryThailand => 'Thailand';

  @override
  String get countryUnitedArabEmirates => 'United Arab Emirates';

  @override
  String get countryUnitedKingdom => 'United Kingdom';

  @override
  String get countryUnitedStates => 'United States';

  @override
  String get countryVietnam => 'Vietnam';

  @override
  String get excelColumnHeaderCity => 'City';

  @override
  String get excelColumnHeaderLocation => 'Location____________________';

  @override
  String get location => 'Location';

  @override
  String get mapCoordinateBackfill => 'Fill map coordinates';

  @override
  String get mapCoordinateBackfillFailed => 'Could not fill map coordinates. Try again later.';

  @override
  String mapCoordinateBackfillResult(int saved, int remaining, String coverage) {
    return 'Saved $saved; $remaining remaining; coverage $coverage%.';
  }

  @override
  String get openMap => 'Navigation';

  @override
  String get openEventLink => 'Open link';

  @override
  String get selectCity => 'Select city';

  @override
  String get switchToMap => 'Switch to map';

  @override
  String get weatherClear => 'Clear';

  @override
  String get weatherDrizzle => 'Drizzle';

  @override
  String get weatherForecast => 'Weather forecast';

  @override
  String get weatherMaximum => 'High';

  @override
  String get weatherMinimum => 'Low';

  @override
  String get weatherMist => 'Mist';

  @override
  String get weatherRain => 'Rain';

  @override
  String get weatherSnow => 'Snow';

  @override
  String get weatherTemperature => 'Temperature';

  @override
  String get weatherThunderstorm => 'Thunderstorm';

  @override
  String get eventMemory => 'Memory';

  @override
  String get memoryAdd => 'Add Memory';

  @override
  String get addRecordToMemoryHint => 'Add this record to memories';

  @override
  String get expandToAddRecordHint => 'Expand to add a record';

  @override
  String get memoryAddError => 'Do you want to add the memory again';

  @override
  String get calendarMemoryOverwriteTitle => 'Overwrite the existing memory?';

  @override
  String get calendarMemoryCreateAction => 'Add memory';

  @override
  String get calendarMemoryOverwriteAction => 'Overwrite memory';

  @override
  String get calendarMemorySourceUnchanged => 'This won’t change the original calendar event or mark it complete.';

  @override
  String get calendarMemoryOverwriteDetails => 'The event’s title, dates and times, location, notes, tags, photo, link and sub-events for the selected day will replace those in the existing memory. Edits to those fields in the memory will be lost.';

  @override
  String get calendarMemoryLookupFailed => 'Could not check whether this event is already in Memories. Nothing was saved.';

  @override
  String get calendarMemoryUpdated => 'Memory updated.';

  @override
  String get memoryAddOk => '✅ Memory Added';

  @override
  String memoryCountForDay(int count) {
    return '$count memories';
  }

  @override
  String memoryCountForMonth(int count) {
    return '$count this month';
  }

  @override
  String memoryJourneySummary(int memoryCount, int dayCount, int cityCount) {
    return '$memoryCount loaded memories across $dayCount days and $cityCount cities';
  }

  @override
  String get memoryTrace => 'Memory Trace';

  @override
  String get memoryTraceZero => 'Go add some memories!';

  @override
  String get memoryNoFilterResults => 'No memories match these filters.';

  @override
  String get memoryMapCities => 'Memories by city';

  @override
  String get memoryMapNoCities => 'No cities match these filters. Try adjusting your search or dates.';

  @override
  String get memoryNextPageFailed => 'Couldn’t load the next page.';

  @override
  String get memoryNoPhoto => 'No photo attached';

  @override
  String get memoryPhotoAdd => 'Add photo';

  @override
  String get memoryPhotoReplace => 'Replace photo';

  @override
  String get memoryPhotoRemove => 'Remove photo';

  @override
  String get memoryPhotoPreviewTitle => 'Preview new photo';

  @override
  String get memoryPhotoUse => 'Use this photo';

  @override
  String get memoryPhotoReadFailed => 'Could not read this photo.';

  @override
  String get memoryPhotoMissingOriginal => 'The original photo was not loaded. Reopen the memory before saving to keep its photo.';

  @override
  String get accountAlreadyExists => 'Account already exists';

  @override
  String get accountCreate => 'Create';

  @override
  String get changeAccountImage => 'Change account image';

  @override
  String get createAccountingAccount => 'Create accounting account';

  @override
  String get createPointsAccount => 'Create points account';

  @override
  String get accountDefault => 'Default';

  @override
  String accountDeleteConfirmation(String name) {
    return 'Delete $name?';
  }

  @override
  String get accountingSpeechHint => 'For example: add/subtract an amount';

  @override
  String get accountingSpeechExample => 'Tap to speak, for example: lunch expense 120; salary income 30,000';

  @override
  String get accountListEmpty => 'No account has been created yet. Create one before selecting it.';

  @override
  String get ledgerAccountOverviewEmpty => 'You don’t have any accounts in this category yet.';

  @override
  String get ledgerAccountSearchEmpty => 'No accounts match your search. Try another keyword.';

  @override
  String get accountListLoadFailed => 'Could not load the account list. Please try again later';

  @override
  String get ledgerQuickAccountMissing => 'This account could not be found. Please select an account again.';

  @override
  String get memoryExportCloudScope => 'Exports cloud memories dated from 29 days ago through two years from today.';

  @override
  String get memoryExportDeviceScope => 'Exports all memories available to this account on this device, with no date limit.';

  @override
  String get memoryExportFiltersIgnored => 'Current search, city and date filters do not apply.';

  @override
  String get memoryExportNotBackup => 'This Excel file is not a complete backup.';

  @override
  String get memoryExportEmpty => 'No memories to export.';

  @override
  String get accountMaster => 'Master';

  @override
  String get accountName => 'Account name';

  @override
  String get accountNew => 'New account';

  @override
  String get accountPersonal => 'Personal';

  @override
  String get accountProject => 'Journey';

  @override
  String get accountRecords => 'Account Records';

  @override
  String get accountSwitchCurrency => 'Switch currency';

  @override
  String get currencyLabel => 'Currency';

  @override
  String get editRecord => 'Edit record';

  @override
  String get homeInsightConnectAccounts => 'Choose money and points accounts to review your day in one step.';

  @override
  String get quickAddAccounting => 'Quick money entry';

  @override
  String get recordAllCategories => 'All categories';

  @override
  String get recordCategoryArts => 'Arts';

  @override
  String get recordCategoryBonus => 'Bonus';

  @override
  String get recordCategoryClothing => 'Clothing';

  @override
  String get recordCategoryEducation => 'Education';

  @override
  String get recordCategoryEntertainment => 'Entertainment';

  @override
  String get recordCategoryFitness => 'Fitness';

  @override
  String get recordCategoryFood => 'Food';

  @override
  String get recordCategoryHousing => 'Housing';

  @override
  String get recordCategoryIntelligence => 'Intelligence';

  @override
  String get recordCategoryInvestmentIncome => 'Investment income';

  @override
  String get recordCategoryOtherIncome => 'Other income';

  @override
  String get recordCategoryRefund => 'Refund';

  @override
  String get recordCategoryReserved => 'Reserved';

  @override
  String get recordCategorySalary => 'Salary';

  @override
  String get recordCategoryTransportation => 'Transportation';

  @override
  String get recordCategoryUncategorized => 'Uncategorized';

  @override
  String get recordCategoryVirtue => 'Virtue';

  @override
  String get recordDate => 'Date';

  @override
  String get ledgerSummaryTitle => 'Period summary';

  @override
  String get ledgerSummaryScope => 'Totals include all matching records, not just the loaded page.';

  @override
  String get ledgerUndated => 'No date';

  @override
  String get recordNetChange => 'Net change';

  @override
  String get recordPleaseConfirm => 'Please confirm';

  @override
  String get tapToEditRecordHint => 'Click or tap to edit this entry';

  @override
  String get recordPrimaryCategory => 'Category';

  @override
  String get recordSearchHint => 'Search description or subcategory';

  @override
  String get recordSecondaryCategory => 'Custom subcategory (optional)';

  @override
  String get recordSubmit => 'Submit';

  @override
  String get recordTime => 'Time';

  @override
  String get recordValue => 'Value';

  @override
  String get selectAccount => 'Select account';

  @override
  String get todayIncomeExpense => 'Today\'s Net';

  @override
  String get eventPointDecrease => 'Deduct points';

  @override
  String get eventPointIncrease => 'Add points';

  @override
  String get pointGroup => 'Group';

  @override
  String get pointsRecord => 'Points Record';

  @override
  String get pointsSpeechHint => 'For example: add/subtract points';

  @override
  String get pointsSpeechExample => 'Tap to speak, for example: exercise plus 10 points; late minus 2 points';

  @override
  String get pointsUnit => 'points';

  @override
  String get quickAddPoints => 'Quick points entry';

  @override
  String get todayPoints => 'Today\'s Points';

  @override
  String get totalPoints => 'Total Points';

  @override
  String get activeQuestion => 'Active';

  @override
  String get addQuestion => 'Add question';

  @override
  String get adminQuestionBank => 'Admin question bank';

  @override
  String get allQuestionStatuses => 'All statuses';

  @override
  String get completedGrammarQuestion => 'Complete question with the answer (for example, We are young)';

  @override
  String get customQuestionGroup => '+ Create a new category';

  @override
  String get deactivateQuestion => 'Deactivate question';

  @override
  String get duplicateQuestion => 'The same question and answer already exist in your selected question group.';

  @override
  String get editQuestion => 'Edit question';

  @override
  String get game => 'Game';

  @override
  String get gameFailed => 'Fail';

  @override
  String get gameContinue => 'Continue playing';

  @override
  String get gameChoose => 'Choose a game';

  @override
  String get gameManagement => 'Question & level management';

  @override
  String get gameProgressNote => 'Progress note';

  @override
  String get gameResumeUnknown => 'Older progress does not identify the original question bank. Select a game, bank and level to play.';

  @override
  String get gameSelectionExpired => 'This saved selection is no longer available. Choose a game, question bank and level again.';

  @override
  String get gameBankNotDownloaded => 'This question bank has not been downloaded to this device.';

  @override
  String get gameBankNoPlayable => 'There are no playable questions in this bank for this level.';

  @override
  String get gameBankReadFailed => 'Could not read this question bank. Retry without changing your selection.';

  @override
  String get gameLevel => 'Level';

  @override
  String get gameRoundTryAgain => 'Try again';

  @override
  String get gameRoundBackToLevels => 'Return to level selection';

  @override
  String get gameRoundBonus => 'Bonus challenge';

  @override
  String get gameRoundPracticeOnly => 'Offline practice · Not counted toward progress';

  @override
  String get gameLevelPickerTitle => 'Choose a level';

  @override
  String get gameLevelBuiltIn => 'Built-in levels';

  @override
  String get gameLevelCurrent => 'Current selection';

  @override
  String get gameLevelLastPlayed => 'Last played';

  @override
  String get gameLevelLocked => 'Locked';

  @override
  String get gameLevelPassed => 'Passed';

  @override
  String get gameLevelCheckOnStart => 'Questions checked when you start';

  @override
  String get gameLevelPlayable => 'Playable';

  @override
  String get gameNoRecords => 'No game records';

  @override
  String get gameUnlockedLevels => 'Unlocked levels';

  @override
  String get gameHistoryAttempts => 'Attempts';

  @override
  String get gameHistoryPasses => 'Passes';

  @override
  String get gameHistoryBest => 'Best score';

  @override
  String get gameHistoryScope => 'Summary covers only the records loaded below. Offline practice is not included.';

  @override
  String get gameHistoryTitle => 'Play history';

  @override
  String get gameHistoryUnknownDate => 'Date not recorded';

  @override
  String get gameHistoryAppendFailed => 'Could not load older records.';

  @override
  String get gamePassed => 'Pass!';

  @override
  String get puzzleChallengePrompt => 'Would you like to play an optional language challenge?';

  @override
  String gameProgressSummary(int passed, int total) {
    return 'Passed $passed of $total levels';
  }

  @override
  String gameRecentBestScore(String score) {
    return 'Recent best $score';
  }

  @override
  String gameRecentPracticeSummary(int attempts, int passed) {
    return '$attempts recent attempts, $passed passed';
  }

  @override
  String get gameScore => 'Score';

  @override
  String gameScoreValue(num score) {
    return 'Score: $score';
  }

  @override
  String get gameStart => 'Start';

  @override
  String gameTitleScore(String game, num score) {
    return '$game ($score/100)';
  }

  @override
  String get grammarAnswerMustAppear => 'The complete question must contain the correct answer so the blank can be created automatically.';

  @override
  String get grammarBaseWord => 'Base word (for example, head)';

  @override
  String get grammarQuestionHelp => 'For grammar questions, enter a complete sentence such as We are young; are becomes the blank automatically. For the plural category, enter only head and heads.';

  @override
  String get inactiveQuestion => 'Inactive';

  @override
  String get japaneseTranslationQuestionHelp => 'Enter Japanese in Question and its translation in Correct answer. Create at least 3 questions in the same group.';

  @override
  String get koreanTranslationQuestionHelp => 'Enter Korean in Question and its translation in Correct answer. Create at least 3 questions in the same group.';

  @override
  String get leaveGameConfirmation => 'Leave this game and return to the previous page?';

  @override
  String get gameExitTitle => 'Leave this round?';

  @override
  String get gameExitKeepPlaying => 'Keep playing';

  @override
  String get gameExitLeave => 'Leave round';

  @override
  String get gameExitRestartNotice => 'This round can’t be resumed. Next time, you’ll start the level from the beginning.';

  @override
  String get gameExitScoreUnavailable => 'Round score: —';

  @override
  String gameExitRoundScore(num score) {
    return 'Round score: $score';
  }

  @override
  String get localQuestionBankOnly => 'Local mode only uses your question bank on this device. The admin question bank is unavailable.';

  @override
  String get monominoGameTitle => 'Monomino Game';

  @override
  String get myQuestionBank => 'My question bank';

  @override
  String get myQuestionBankEmpty => 'Your question bank has no questions available for this level. Add a question first.';

  @override
  String get myQuestions => 'View my questions';

  @override
  String get questionSearchGuidance => 'Search first; add a question when no result is found';

  @override
  String get jumpToScheduleSection => 'Open the upcoming schedules section';

  @override
  String get jumpToAccountingSection => 'Open the accounting section';

  @override
  String get jumpToPointsSection => 'Open the points section';

  @override
  String get newQuestionGroup => 'New category name';

  @override
  String get noMyQuestions => 'You have not added any questions for this game yet.';

  @override
  String get polyominoGameTitle => 'Polyomino Game';

  @override
  String get puzzleMapTitle => 'Puzzle Map';

  @override
  String get question => 'Question';

  @override
  String get questionAdded => 'Question added to your question bank';

  @override
  String get questionBank => 'Question bank';

  @override
  String get questionBankInsufficient => 'The selected question bank does not have enough questions for this level.';

  @override
  String get questionDeactivated => 'Question deactivated.';

  @override
  String get questionDeleted => 'Question deleted';

  @override
  String get questionExample => 'Question example';

  @override
  String get questionGroup => 'Question group';

  @override
  String get questionGroupLevelNumber => 'Level number after the category (blank means 1)';

  @override
  String get questionGroupLevelRange => 'The level number must be between 1 and 30.';

  @override
  String get questionHasAnswersDeleteBlocked => 'This question has answer history and cannot be deleted. You can deactivate it instead.';

  @override
  String get questionReactivated => 'Question reactivated.';

  @override
  String get questionStatus => 'Question status';

  @override
  String get questionNotebookAnswers => 'Show or hide answers';

  @override
  String questionNotebookLevel(int level) {
    return 'Opened from level $level · All levels are listed';
  }

  @override
  String get questionDraftPreview => 'Draft preview';

  @override
  String get questionDraftPreviewEmpty => 'Start entering the question or answer to see a preview.';

  @override
  String get questionEditorExamples => 'Writing tips and examples';

  @override
  String get questionEditorOptionalFeedback => 'Optional feedback';

  @override
  String questionEditorEntryLevel(int level) {
    return 'Opened from level $level';
  }

  @override
  String get questionNotebookAllGroups => 'All groups';

  @override
  String get questionNotebookNoMatches => 'No questions match these filters';

  @override
  String get questionNotebookAppendFailed => 'Could not load the next page.';

  @override
  String get questionStatusUpdateFailed => 'Question status could not be updated. Please try again.';

  @override
  String get questionUpdated => 'Question updated';

  @override
  String get reactivateQuestion => 'Reactivate question';

  @override
  String get recordCategorySocial => 'Social';

  @override
  String get translationAdventureTitle => 'Word Collecting Adventure';

  @override
  String get scratchGameTitle => 'Block Commands';

  @override
  String get scratchMazeTitle => 'Block Maze';

  @override
  String get sentenceOrWord => 'Complete word or correct sentence';

  @override
  String get sentenceQuestionHelp => 'Enter a complete word or correct sentence, such as mother or I love apples. It will be split into rearrangeable parts automatically.';

  @override
  String get socialTitle => 'Social';

  @override
  String get speakingQuestionHelp => 'Enter the word or sentence the user should read aloud. Example: Nice to meet you.';

  @override
  String get threeQuestionsRequired => 'This question bank needs at least 3 available questions for the current level.';

  @override
  String get translationQuestionHelp => 'Enter the source text and its translation. Create at least 3 questions in the same group so the game can generate two incorrect choices.';

  @override
  String get translationTitle => 'Translation';

  @override
  String get wordSearchQuestionHelp => 'Enter an English word in Question and its meaning in Correct answer. Example: apple / 蘋果.';

  @override
  String get wordSentenceBuilderTitle => 'Word and Sentence Builder';

  @override
  String get adminUserExistingPlans => 'Existing user pricing versions';

  @override
  String get adminVendorExistingPlans => 'Existing pricing versions';

  @override
  String get businessHours => 'Business hours';

  @override
  String get businessPlan => 'Business Plan';

  @override
  String get dataCleanupLocalExplanation => 'Device data is unlimited. You can clear all personal data stored on this device.';

  @override
  String get planTitle => 'Plan title';

  @override
  String get selectTemplate => 'Select template';

  @override
  String get untitledPlan => 'Untitled plan';

  @override
  String vendorCurrentPlan(String plan) {
    return 'Current plan: $plan';
  }

  @override
  String get vendorPlanAnalyticsUnavailable => 'Analytics are not included in this plan';

  @override
  String vendorPlanAnalyticsDays(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Analytics for the latest $countString days';
  }

  @override
  String get vendorPlanCustomName => 'Custom plan';

  @override
  String get vendorPlanFreeName => 'Free plan';

  @override
  String get vendorPlanGrowthName => 'Growth plan';

  @override
  String get vendorPlanPartnerName => 'Partner plan';

  @override
  String get vendorViewPlans => 'View plans';

  @override
  String get privateFeatureAccessTitle => 'Private feature access';

  @override
  String get privateFeatureStockForAdmins => 'Also allow other administrators to use Stock';

  @override
  String get privateFeatureHandbookForAdmins => 'Also allow other administrators to use Mina Handbook';

  @override
  String get privateFeatureAccessDescription => 'Only this account can change access. Other administrators can use their own handbook online; they cannot access yours.';

  @override
  String get privateFeatureAccessSaveFailed => 'Could not save access. Please try again.';

  @override
  String get stock => 'Stock';

  @override
  String stockClosingPrice(String value) {
    return 'Closing price: $value';
  }

  @override
  String get stockDashboardTitle => '📊 Market dashboard';

  @override
  String get stockForeignBuy => 'Net foreign buy ranking';

  @override
  String get stockForeignSell => 'Net foreign sell ranking';

  @override
  String get stockReadTimeout => 'Loading timed out. Please retry.';

  @override
  String get stockSourceCloud => 'Cloud data';

  @override
  String get stockSourceBackend => 'Server data';

  @override
  String get stockLoadFailed => 'Stock data could not be loaded. Please try again.';

  @override
  String get stockNet => 'Net';

  @override
  String get stockNoData => 'No stock data is currently available.';

  @override
  String get stockRetry => 'Load latest data';

  @override
  String get stockSelectDate => 'Stock date';

  @override
  String get stockThousandLots => ' thousand lots';

  @override
  String stockTradingVolume(String value) {
    return 'Trading volume: $value lots';
  }

  @override
  String get stockUpdateFailed => 'The stock update failed. The last available data is still displayed.';

  @override
  String get stockUpdateInProgress => 'Stock data and model are updating. New results will appear automatically.';

  @override
  String get stockUpdateSucceeded => 'Stock data and model update completed.';

  @override
  String get feedback => 'Feedback';

  @override
  String get feedbackContent => 'Content';

  @override
  String feedbackProcessedBy(String name, String time) {
    return 'Processed by $name at $time';
  }

  @override
  String get feedbackPurpose => 'Purpose';

  @override
  String get feedbackRequired => 'Purpose and content are required.';

  @override
  String feedbackSendFailed(String error) {
    return 'Could not send feedback: $error';
  }

  @override
  String get feedbackSent => 'Feedback sent successfully.';

  @override
  String get statusCompleted => 'Completed';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusPending => 'Pending';

  @override
  String get acceptLegalTermsRequired => 'Please agree to the Privacy Policy and Terms of Service before registering.';

  @override
  String get accountDeletionCancellationPending => 'Cancellation is waiting for administrator confirmation.';

  @override
  String get accountDeletionCancellationSubmitted => 'Cancellation requested. Waiting for administrator confirmation.';

  @override
  String get accountDeletionCancelRequest => 'Cancel request';

  @override
  String get accountDeletionCompleted => 'Your deletion request was sent to an administrator.';

  @override
  String accountDeletionFailed(Object message) {
    return 'Account deletion failed: $message';
  }

  @override
  String get accountDeletionPending => 'Request pending';

  @override
  String get accountDeletionPendingDescription => 'Your account deletion request is waiting for administrator review. You can request cancellation if you no longer want to delete the account.';

  @override
  String get accountDeletionRequestDescription => 'Your request will be sent to an administrator. The account and related data will be deleted only after approval.';

  @override
  String get accountMenuAccountDeletion => 'Delete account';

  @override
  String get accountDeletionAdminReviewHint => 'Submit an account and data deletion request for administrator review.';

  @override
  String get accountMenuDataExport => 'Export data';

  @override
  String get adminAccountDeletionCancellationConfirmed => 'Cancellation confirmed and the original deletion request was removed.';

  @override
  String get adminAccountDeletionCancellationRequested => 'The user requested cancellation of account deletion.';

  @override
  String get adminAccountDeletionCompleted => 'The account and its related data were deleted.';

  @override
  String get adminAccountDeletionConfirmCancellation => 'Confirm cancellation';

  @override
  String get agreeToLegalTermsPrefix => 'I have read and agree to the ';

  @override
  String dataExportCompleted(Object path) {
    return 'Your data export is ready: $path';
  }

  @override
  String dataExportFailed(Object message) {
    return 'Data export failed: $message';
  }

  @override
  String get dataExportIncludedPages => 'Included pages: calendar, memories, accounting records, and point records.';

  @override
  String get dataExportRequestDescription => 'Your personal data will be downloaded as Excel. Recommended events and attractions are excluded; the workbook lists all included data.';

  @override
  String get dataExportSummarySheet => 'Export summary';

  @override
  String get exportExcel => 'Export';

  @override
  String get exportFailed => '❌ Export failed';

  @override
  String get exportInProgress => '❌ The previous file export is still in progress.';

  @override
  String get exportSuccess => '✅ Export successful';

  @override
  String get legalDocumentRead => 'Read';

  @override
  String get legalDocumentReadComplete => 'Reading complete';

  @override
  String get legalTermsConnector => ' and ';

  @override
  String get noEventsToExport => '❌ No events to export';

  @override
  String get notSupportExport => '⚠️ Not support export';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get readLegalTermsRequired => 'Please read both the Privacy Policy and Terms of Service before agreeing.';

  @override
  String get requestAccountDeletion => 'Request account deletion';

  @override
  String get requestDataExport => 'Request personal data export';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get totalIncomeExpense => 'Total Net';

  @override
  String get monthlyIncomeExpense => 'This Month’s Net';

  @override
  String get monthlyPoints => 'This Month’s Points';

  @override
  String get recordStatistics => 'Statistics';

  @override
  String get viewCharts => 'View charts';

  @override
  String get cumulativeMonthly => 'Cumulative total';

  @override
  String get monthlyNet => 'Monthly net';

  @override
  String get lastTwelveMonths => 'Last 12 months';

  @override
  String get statisticsPeriodNet => 'Net for this period';

  @override
  String get statisticsAccountTotal => 'Full account total';

  @override
  String get statisticsTapMonth => 'Select a month to see its value';

  @override
  String get invalidEventDateRange => 'The end date cannot be before the start date.';

  @override
  String get eventScheduleDateUnset => 'No date set';

  @override
  String get eventScheduleTimeUnset => 'No time set';

  @override
  String get eventScheduleCrossDay => 'Across days';

  @override
  String eventScheduleTimeAligned(String time) {
    return 'End time $time was earlier than the start; it was aligned to the start time.';
  }

  @override
  String get activityPerformance => 'Activity Insights';

  @override
  String get attractionPerformance => 'Attraction Insights';

  @override
  String get viewPerformance => 'View insights';

  @override
  String get personalActivityPerformanceHint => 'Insights for activities you created';

  @override
  String get personalActivityPerformanceTitle => 'My Activity Insights';

  @override
  String get personalAttractionPerformanceHint => 'Insights for attractions you created';

  @override
  String get personalAttractionPerformanceTitle => 'My Attraction Insights';

  @override
  String get performanceActive => 'Not expired';

  @override
  String get performanceExpiryMonth => 'Expiry month';

  @override
  String get performanceOverview => 'Engagement overview';

  @override
  String get performanceContents => 'Content details';

  @override
  String get performancePeriodHint => 'Select a month to show content expiring that month. Unexpired shows all unexpired content and clears the month. Metrics are lifetime totals.';

  @override
  String get performanceNoExpiry => 'No expiry date';

  @override
  String get performanceSearchHint => 'Name or city';

  @override
  String get performanceHideZeroHint => 'Content without statistics is not shown.';

  @override
  String get performanceTimeout => 'The request timed out. Retry or narrow your search.';

  @override
  String get statisticsNoData => 'No data to display';

  @override
  String get performanceMetricShareHint => 'Share: this item / filtered total';

  @override
  String performanceMetricShareLabel(String metric) {
    return '$metric: this item / filtered total';
  }

  @override
  String get performanceMetricShareExplanation => 'The numerator is this item\'s value; the denominator is the same metric\'s total for the current month filter and search. For example, 25/100 means 25%. These figures are not unique visitor counts.';

  @override
  String get recommendationReport => 'Report content';

  @override
  String get recommendationReportCopyright => 'Copyright infringement';

  @override
  String get recommendationReportInappropriate => 'Inappropriate content';

  @override
  String get recommendationBlockAuthor => 'Block author';

  @override
  String get recommendationBlockExplanation => 'Hide recommendations from this author. You can undo this in Account Security.';

  @override
  String get recommendationReportExplanation => 'Reporting temporarily unpublishes this item until an administrator reviews it.';

  @override
  String get recommendationModerationFailed => 'Could not complete the moderation action. Try again.';

  @override
  String get recommendationAuthorBlocked => 'Author blocked.';

  @override
  String get recommendationReportSent => 'Report sent. The item is hidden pending review.';

  @override
  String get recommendationReports => 'Content reports';

  @override
  String get recommendationBlockedAuthors => 'Blocked authors';

  @override
  String get recommendationSubmissionRightsReminder => 'Only submit text, covers and sub-event materials you created or have permission to share publicly. Credit or a source link does not replace permission. Review checks whether your submission is complete; it does not verify permission.';

  @override
  String get recommendationAuthorUnpublish => 'Make unpublished';

  @override
  String get recommendationAuthorUnpublishHint => 'This removes the submission from public recommendations without deleting it. An administrator must review it again before it can go public.';

  @override
  String get recommendationAuthorUnpublished => 'Submission is now unpublished.';

  @override
  String get recommendationAuthorUnpublishFailed => 'Could not make the submission unpublished. Please try again.';

  @override
  String get recommendationPrivateSubmissionHint => 'This submission is not visible to the public.';

  @override
  String get recommendationDismissReport => 'Dismiss report';

  @override
  String get recommendationUnblock => 'Unblock';

  @override
  String get recommendationReusePermission => 'Reuse permission';

  @override
  String get recommendationReuseHelp => 'Record the rights basis and credit before making imported content public. Content approval is a separate step.';

  @override
  String get recommendationReuseEvidence => 'Source and permission or facts-only basis';

  @override
  String get recommendationReuseCredit => 'Credit shown to readers';

  @override
  String get recommendationReuseApprovalRequired => 'Confirm the permission to reuse this content before publishing.';

  @override
  String get recommendationReuseRequired => 'Required';

  @override
  String get recommendationRevokeReuse => 'Revoke reuse permission';

  @override
  String get recommendationPostingSuspended => 'Posting is temporarily unavailable. Please contact an administrator.';

  @override
  String get recommendationPostingSuspensions => 'Posting suspensions';

  @override
  String get recommendationSuspendPosting => 'Suspend posting';

  @override
  String get recommendationRestorePosting => 'Restore posting';

  @override
  String get recommendationKeepUnpublished => 'Keep unpublished';

  @override
  String get recommendationRepublish => 'Republish';

  @override
  String get recommendationManualReviewExplanation => 'Before switching to standard review, clear the description, cover, and sub-events. Keep only basic facts and the original link. The saved item remains unpublished. To retain material, keep reuse review.';

  @override
  String get recommendationManualReviewCleanDraftRequired => 'Clear the description, cover, and sub-events before switching, or keep reuse review.';

  @override
  String get recommendationKeepReuseReview => 'Keep reuse review';

  @override
  String get recommendationManualReview => 'Use standard review';

  @override
  String get puzzleMapCredits => 'Map credits and license';

  @override
  String get puzzleMapChanges => 'Life Pilot converted the original to PNG, added attribution and divides the image into puzzle pieces. The adaptation uses the same license.';

  @override
  String get puzzleMapOriginal => 'View original on Wikimedia Commons';

  @override
  String get puzzleMapDownload => 'Download adapted PNG';

  @override
  String get puzzleMapDownloadFailed => 'Could not export the map.';

  @override
  String get recommendationAlreadyReported => 'You have already reported this submission.';

  @override
  String get recommendationReviewLoadMore => 'Load more reports';

  @override
  String get recommendationReviewVersionChanged => 'The content has changed. The report is still pending. Review the latest version before confirming publication.';

  @override
  String get recommendationMaterialsReviewHint => 'Check that the body, cover and sub-event information is complete. This review does not certify rights. Any required reuse permission must already be documented before publication.';

  @override
  String recommendationReviewSource(String value) {
    return 'Source: $value';
  }

  @override
  String get recommendationReviewNoImportSource => 'Not marked as imported';

  @override
  String recommendationReviewCredit(String value) {
    return 'Public credit: $value';
  }

  @override
  String get recommendationReviewCreditMissing => 'Not recorded';

  @override
  String get recommendationReviewSourceHint => 'Before publishing, check the source and credit. Credit does not replace permission.';

  @override
  String get recommendationReviewSourceUnavailable => 'Source and credit are not available for this review.';

  @override
  String recommendationReviewAcquisition(String value) {
    return 'Acquisition status: $value';
  }

  @override
  String get recommendationReviewAcquisitionVerified => 'Approved for acquisition, not for public reuse';

  @override
  String get recommendationReviewAcquisitionProvisional => 'Provisional: acquisition and staging permission unverified';

  @override
  String get recommendationReviewAcquisitionNotAllowed => 'Not currently approved for acquisition or disabled';

  @override
  String get recommendationReviewAcquisitionUnknown => 'Status unavailable';

  @override
  String get eventRefreshSourceResults => 'Source refresh results';

  @override
  String get eventRefreshSourceResultsHint => 'Shows sources attempted in this run. Read counts are parsed events; unconfirmed rows may already have been saved.';

  @override
  String get eventRefreshSourceReadFailed => 'Read failed';

  @override
  String get eventRefreshSourceWriteUnconfirmed => 'Processing incomplete';

  @override
  String get eventRefreshSourceEmpty => 'No events to import';

  @override
  String get eventRefreshSourceSucceeded => 'Read complete';

  @override
  String eventRefreshSourceFetched(String value) {
    return 'Read: $value';
  }

  @override
  String eventRefreshSourceInserted(String value) {
    return 'Added: $value';
  }

  @override
  String eventRefreshSourceDuplicates(String value) {
    return 'Duplicates: $value';
  }

  @override
  String eventRefreshSourceRejected(String value) {
    return 'Skipped: $value';
  }

  @override
  String eventRefreshSourceFailedCount(String value) {
    return 'Failed or unconfirmed: $value';
  }

  @override
  String get recommendationReviewBody => 'Main text checked';

  @override
  String get recommendationReviewCover => 'Cover checked';

  @override
  String get recommendationReviewSubEvents => 'Sub-event text and images checked';

  @override
  String get recommendationExternalCoverLinkOnly => 'External covers are not embedded. Use the original site link when available.';

  @override
  String get copyrightContact => 'Copyright notices and counter-notices';

  @override
  String get darkNotebookMode => 'Dark notebook mode';

  @override
  String get recommendationNoMatches => 'No recommendations match these filters.';

  @override
  String get recommendationFavorite => 'Save';

  @override
  String get recommendationOpenSource => 'Open original site';

  @override
  String get ledgerCurrentFilters => 'Current filters';

  @override
  String get ledgerSourceSchedule => 'Schedule';

  @override
  String get ledgerAllAccountEntries => 'All account entries';

  @override
  String get ledgerAccountFilteredEntries => 'Account entries · Current filters';

  @override
  String get ledgerAllDates => 'All dates';

  @override
  String get ledgerFilterDates => 'Filter by date';

  @override
  String get ledgerClearDates => 'Clear dates';

  @override
  String get ledgerApplyDates => 'Apply';

  @override
  String get ledgerLoadMore => 'Load more';

  @override
  String get ledgerNextPageFailed => 'Couldn’t load the next page';

  @override
  String get ledgerClearFilters => 'Clear filters';

  @override
  String get ledgerNoRecords => 'No records yet';

  @override
  String get ledgerNoFilterMatches => 'No records match these filters';

  @override
  String get ledgerEntryCurrency => 'Entry currency';

  @override
  String get ledgerAccountMainCurrency => 'Account main currency';

  @override
  String get ledgerMainCurrencyUnavailable => 'Unavailable';

  @override
  String get ledgerNewMainCurrency => 'New main currency';

  @override
  String get ledgerCurrencyCodeSearch => 'Search currency code';

  @override
  String get ledgerCurrencyNoMatches => 'No matching currency';

  @override
  String get ledgerRecordBackToToday => 'Back to today';

  @override
  String get ledgerDiscardUnsentProposal => 'Discard unsent proposal';

  @override
  String get ledgerAmountInvalid => 'Enter an amount greater than zero.';

  @override
  String get ledgerPointsInvalid => 'Enter a whole number greater than zero.';

  @override
  String get ledgerPointsProposalLimit => 'This value exceeds the proposal limit.';

  @override
  String get ledgerDeleteEntireAccount => 'Delete the entire account?';

  @override
  String get ledgerKeepAccount => 'Keep account';

  @override
  String get ledgerAccountDeviceOnly => 'This device only · Not shared';

  @override
  String get ledgerDeleteAccountImpact => 'The account will be disabled and removed from the overview. Its existing entries will not be erased.';
}
