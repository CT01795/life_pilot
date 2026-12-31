import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh')
  ];

  /// Default storage choice for new personal accounts
  ///
  /// In en, this message translates to:
  /// **'Default storage for new personal accounts'**
  String get adminNewAccountStorageDefault;

  /// Explains the scope of the default storage setting
  ///
  /// In en, this message translates to:
  /// **'Save a default for future personal accounts. Existing accounts, saved choices and vendor accounts will not change.'**
  String get adminNewAccountStorageGuide;

  /// First sign-in instructions for switching between device and cloud storage
  ///
  /// In en, this message translates to:
  /// **'To move from Cloud to This Device, choose This Device in Data Storage and confirm. To move back, choose Cloud and confirm. The move requires a connection; the destination plan and its limits apply. Device data does not sync automatically.'**
  String get newAccountStorageGuide;

  /// Compact label for the offline workspace
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineModeLabel;

  /// An attached photo cannot be viewed without a connection
  ///
  /// In en, this message translates to:
  /// **'This photo isn’t available offline.'**
  String get offlineImageUnavailable;

  /// Copy the event address to the device clipboard
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get offlineCopyAddress;

  /// Copy the event website link to the device clipboard
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get offlineCopyLink;

  /// Confirmation after copying an event address or link
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get offlineReferenceCopied;

  /// Short in-place feedback after copying an event address or link
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get eventReferenceCopied;

  /// Label for offline use of this device
  ///
  /// In en, this message translates to:
  /// **'Use this device offline'**
  String get offlineUseDevice;

  /// Label for setting or resetting offline PIN
  ///
  /// In en, this message translates to:
  /// **'Set or reset offline PIN'**
  String get offlineSetPin;

  /// Hint for offline PIN setup
  ///
  /// In en, this message translates to:
  /// **'Choose an 8–12 digit PIN. Offline access lasts up to 7 days and never extends a paid plan.'**
  String get offlineSetupHint;

  /// Label for offline PIN
  ///
  /// In en, this message translates to:
  /// **'Offline PIN'**
  String get offlinePin;

  /// Label for confirming offline PIN
  ///
  /// In en, this message translates to:
  /// **'Confirm offline PIN'**
  String get offlineConfirmPin;

  /// Shown when offline PIN unlock fails
  ///
  /// In en, this message translates to:
  /// **'The PIN is incorrect, access is temporarily locked, or offline permission expired.'**
  String get offlineUnlockFailed;

  /// Shown when offline PIN is saved successfully
  ///
  /// In en, this message translates to:
  /// **'Offline PIN saved on this device. Signing out or switching storage does not erase it. Offline unlock requires an active offline authorization and This Device storage.'**
  String get offlinePinSaved;

  /// Shown when no accounts are eligible for offline access
  ///
  /// In en, this message translates to:
  /// **'No account can currently be unlocked offline.'**
  String get offlineNoEligibleAccounts;

  /// Where to set or reset a PIN before using offline mode
  ///
  /// In en, this message translates to:
  /// **'To set or reset your PIN, first sign in online in this app or browser. Open User Menu → Storage, choose This device, then select Set or reset offline PIN.'**
  String get offlinePinSetupDirections;

  /// Label for locking and switching account
  ///
  /// In en, this message translates to:
  /// **'Lock and switch account'**
  String get offlineLockSwitch;

  /// Label for returning to sign-in while keeping offline access
  ///
  /// In en, this message translates to:
  /// **'Return to sign-in (keep offline access)'**
  String get offlineOnlineSwitch;

  /// Hint for offline workspace
  ///
  /// In en, this message translates to:
  /// **'Offline mode. Changes are saved only on this device.'**
  String get offlineWorkspaceHint;

  /// Hint for reconnecting to online mode
  ///
  /// In en, this message translates to:
  /// **'If you are back online, sign in again with your account password.'**
  String get offlineReconnectHint;

  /// Shown when offline PIN setup fails
  ///
  /// In en, this message translates to:
  /// **'Could not save the offline PIN. Check your account, connection, and local plan.'**
  String get offlineSetupFailed;

  /// Shown when an invalid value is entered
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value.'**
  String get offlineInvalidValue;

  /// Name of the free device plan
  ///
  /// In en, this message translates to:
  /// **'Free device plan'**
  String get subscriptionLocalFreeName;

  /// Description of the free device plan
  ///
  /// In en, this message translates to:
  /// **'You can add or edit device data for free. It does not automatically sync to other devices.'**
  String get subscriptionLocalFreeFeature;

  /// Storage location instructions shown on the personal account registration page
  ///
  /// In en, this message translates to:
  /// **'An administrator sets the default storage location for new personal accounts. After signing in, go to Settings → Data Storage to view or change it.'**
  String get registrationStorageExplanation;

  /// Label for homeUnfinishedPastSchedules
  ///
  /// In en, this message translates to:
  /// **'Unfinished events from the past 3 days'**
  String get homeUnfinishedPastSchedules;

  /// Label for stockRunSelectedDate
  ///
  /// In en, this message translates to:
  /// **'Run for selected date'**
  String get stockRunSelectedDate;

  /// Hint for stockRunSelectedDate
  ///
  /// In en, this message translates to:
  /// **'Only the selected date is processed. Other dates are not deleted.'**
  String get stockRunSelectedDateHint;

  /// Pagination has no further matching records
  ///
  /// In en, this message translates to:
  /// **'There’s no more data'**
  String get noMoreData;

  /// Recipient action to decline a shared ledger
  ///
  /// In en, this message translates to:
  /// **'Stop viewing'**
  String get ledgerDeclineShare;

  /// Confirm that only shared access is removed
  ///
  /// In en, this message translates to:
  /// **'You will lose access to this shared account. The original account data will not be deleted.'**
  String get ledgerDeclineShareExplanation;

  /// Ask before declining a shared ledger
  ///
  /// In en, this message translates to:
  /// **'Stop viewing this shared account?'**
  String get ledgerDeclineShareConfirm;

  /// Shared ledger management action or confirmation
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get ledgerStopSharing;

  /// Shared ledger management action or confirmation
  ///
  /// In en, this message translates to:
  /// **'Stop sharing this account?'**
  String get ledgerStopSharingConfirm;

  /// Shared ledger management action or confirmation
  ///
  /// In en, this message translates to:
  /// **'Allow this person to submit change proposals?'**
  String get ledgerAllowProposalsConfirm;

  /// Shared ledger management action or confirmation
  ///
  /// In en, this message translates to:
  /// **'Stop accepting change proposals? Pending proposals will be rejected.'**
  String get ledgerStopProposalsConfirm;

  /// Allow a shared ledger recipient to replace its image
  ///
  /// In en, this message translates to:
  /// **'Allow image changes'**
  String get ledgerAllowImageChanges;

  /// Remove shared ledger image replacement permission
  ///
  /// In en, this message translates to:
  /// **'Stop image changes'**
  String get ledgerStopImageChanges;

  /// Confirm direct shared ledger image replacement permission
  ///
  /// In en, this message translates to:
  /// **'Allow this person to replace the account image directly without approval?'**
  String get ledgerAllowImageChangesConfirm;

  /// Confirm removal of shared ledger image replacement permission
  ///
  /// In en, this message translates to:
  /// **'Stop allowing this person to change the account image?'**
  String get ledgerStopImageChangesConfirm;

  /// Shared ledger statistics endpoint is not deployed
  ///
  /// In en, this message translates to:
  /// **'Shared account statistics are not set up yet. Contact an administrator.'**
  String get sharedLedgerStatisticsUnavailable;

  /// Shared ledger statistics request failed
  ///
  /// In en, this message translates to:
  /// **'Could not load shared account statistics.'**
  String get sharedLedgerStatisticsLoadFailed;

  /// Label for adminReactivateAccount
  ///
  /// In en, this message translates to:
  /// **'Restore account'**
  String get adminReactivateAccount;

  /// Label for adminAccountReactivated
  ///
  /// In en, this message translates to:
  /// **'Account restored. The user can sign in again.'**
  String get adminAccountReactivated;

  /// Label for adminAccountReactivationPurgeStarted
  ///
  /// In en, this message translates to:
  /// **'Permanent deletion has started. This account cannot be restored.'**
  String get adminAccountReactivationPurgeStarted;

  /// Label for previewAccountImage
  ///
  /// In en, this message translates to:
  /// **'Preview account image'**
  String get previewAccountImage;

  /// Shown when an account has no cover image
  ///
  /// In en, this message translates to:
  /// **'No cover image yet.'**
  String get accountImageMissing;

  /// Shown when a cover image cannot be read or displayed
  ///
  /// In en, this message translates to:
  /// **'Could not load this cover image.'**
  String get accountImageReadFailed;

  /// Shown when changing an account cover image fails
  ///
  /// In en, this message translates to:
  /// **'Could not change the cover. The previous image was kept.'**
  String get accountImageChangeFailed;

  /// Label for ledgerSharedAccount
  ///
  /// In en, this message translates to:
  /// **'Shared account'**
  String get ledgerSharedAccount;

  /// Shown when a batch of files was removed but the account remains disabled
  ///
  /// In en, this message translates to:
  /// **'A batch of files was removed. The account remains disabled. Run deletion again to continue.'**
  String get accountPurgeMoreFiles;

  /// Shown when a deletion is in progress and the user tries to start another one
  ///
  /// In en, this message translates to:
  /// **'This deletion is in progress. Try again later.'**
  String get accountPurgeInProgress;

  /// Label for adminDisableAccount
  ///
  /// In en, this message translates to:
  /// **'Disable account'**
  String get adminDisableAccount;

  /// Label for adminDisabledAccounts
  ///
  /// In en, this message translates to:
  /// **'Disabled accounts'**
  String get adminDisabledAccounts;

  /// Label for accountDisabled
  ///
  /// In en, this message translates to:
  /// **'This account cannot be used.'**
  String get accountDisabled;

  /// Label for ledgerSubmitProposal
  ///
  /// In en, this message translates to:
  /// **'Submit change proposal'**
  String get ledgerSubmitProposal;

  /// Label for ledgerProposalSent
  ///
  /// In en, this message translates to:
  /// **'Proposal sent. It is pending the owner\'s review.'**
  String get ledgerProposalSent;

  /// Label for ledgerStopProposals
  ///
  /// In en, this message translates to:
  /// **'Stop accepting proposals'**
  String get ledgerStopProposals;

  /// Label for ledgerApproveProposal
  ///
  /// In en, this message translates to:
  /// **'Approve proposal'**
  String get ledgerApproveProposal;

  /// Label for ledgerRejectProposal
  ///
  /// In en, this message translates to:
  /// **'Reject proposal'**
  String get ledgerRejectProposal;

  /// Label for ledgerShareAccount
  ///
  /// In en, this message translates to:
  /// **'Share account'**
  String get ledgerShareAccount;

  /// Label for ledgerSharedWithMe
  ///
  /// In en, this message translates to:
  /// **'Accounts shared with me'**
  String get ledgerSharedWithMe;

  /// Label for ledgerAllowProposals
  ///
  /// In en, this message translates to:
  /// **'Allow change proposals'**
  String get ledgerAllowProposals;

  /// Label for ledgerPendingProposals
  ///
  /// In en, this message translates to:
  /// **'Pending proposals'**
  String get ledgerPendingProposals;

  /// Label for adminSpecialAuthorization
  ///
  /// In en, this message translates to:
  /// **'Add special authorization'**
  String get adminSpecialAuthorization;

  /// Label for adminSpecialAuthorizationFee
  ///
  /// In en, this message translates to:
  /// **'Fee (TWD, 0 means free)'**
  String get adminSpecialAuthorizationFee;

  /// Download feedback screenshots only when requested
  ///
  /// In en, this message translates to:
  /// **'View screenshots'**
  String get viewFeedbackScreenshots;

  /// Feedback has no screenshots attached
  ///
  /// In en, this message translates to:
  /// **'No screenshots'**
  String get noFeedbackScreenshots;

  /// Reload the current list
  ///
  /// In en, this message translates to:
  /// **'Refresh list'**
  String get refreshList;

  /// Keep local transfer copies when the cloud deletion response is uncertain
  ///
  /// In en, this message translates to:
  /// **'Cloud cleanup could not be confirmed. Your local copy has been kept. Do not repeat the transfer; refresh and contact an administrator to verify the result.'**
  String get cloudDeleteUnconfirmedLocalCopyKept;

  /// Shown when transferring data to a cloud plan that does not retain individual answers
  ///
  /// In en, this message translates to:
  /// **'Your cloud plan does not retain individual answers. They will be omitted and their device copies removed after transfer succeeds. Game scores and progress will still be transferred.'**
  String get cloudZeroHistoryTransferWarning;

  /// No description provided for @cloudHistoryOmitted.
  ///
  /// In en, this message translates to:
  /// **'Moved to cloud; {count} individual answer records were omitted under your plan.'**
  String cloudHistoryOmitted(int count);

  /// Label for billing cycle
  ///
  /// In en, this message translates to:
  /// **'Billing cycle'**
  String get billingCycle;

  /// Label for billingMonthly
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get billingMonthly;

  /// Label for billingQuarterly
  ///
  /// In en, this message translates to:
  /// **'Quarterly'**
  String get billingQuarterly;

  /// No description provided for @billingMonthlyPrice.
  ///
  /// In en, this message translates to:
  /// **'NT\${price} per month'**
  String billingMonthlyPrice(int price);

  /// Label for billingPeriodPrice
  ///
  /// In en, this message translates to:
  /// **'Price per billing period (TWD)'**
  String get billingPeriodPrice;

  /// Label for cloudAnswerRetention
  ///
  /// In en, this message translates to:
  /// **'Cloud answer history days (0 = do not retain)'**
  String get cloudAnswerRetention;

  /// Label for answerHistoryNotRetained
  ///
  /// In en, this message translates to:
  /// **'Cloud answer history is not retained'**
  String get answerHistoryNotRetained;

  /// Label for coreQuotaExplanation
  ///
  /// In en, this message translates to:
  /// **'Calendar events, accounting entries, points entries and memories each have a separate limit.'**
  String get coreQuotaExplanation;

  /// Label for coreQuotaWithoutPoints
  ///
  /// In en, this message translates to:
  /// **'Calendar events, accounting entries and memories each have a separate limit.'**
  String get coreQuotaWithoutPoints;

  /// Label for localImagesDeviceOnly
  ///
  /// In en, this message translates to:
  /// **'Device images use device storage; cloud image capacity is not included.'**
  String get localImagesDeviceOnly;

  /// Label for cloudSubmissionExplanation
  ///
  /// In en, this message translates to:
  /// **'Even when you use device storage, event and place submissions go to the cloud. Your cloud plan sets the limit, and only unexpired submissions count.'**
  String get cloudSubmissionExplanation;

  /// Label for cloudPlanSubmissionQuotaExplanation
  ///
  /// In en, this message translates to:
  /// **'Events and places have separate submission limits. Only unexpired submissions count.'**
  String get cloudPlanSubmissionQuotaExplanation;

  /// Label for localFreeCloudSubmissionExplanation
  ///
  /// In en, this message translates to:
  /// **'If you have no other active cloud entitlement, the limits of the applicable free cloud plan apply.'**
  String get localFreeCloudSubmissionExplanation;

  /// Label for activeEventSubmissions
  ///
  /// In en, this message translates to:
  /// **'Unexpired event submissions'**
  String get activeEventSubmissions;

  /// Label for activePlaceSubmissions
  ///
  /// In en, this message translates to:
  /// **'Unexpired place submissions'**
  String get activePlaceSubmissions;

  /// Shown when the subscription configuration is missing or invalid
  ///
  /// In en, this message translates to:
  /// **'No applicable allowance is configured. Read only: adding, editing and deleting are unavailable. Contact the administrator.'**
  String get subscriptionConfigurationMissing;

  /// Label for recordInputInvalid
  ///
  /// In en, this message translates to:
  /// **'Enter a description and a value greater than zero.'**
  String get recordInputInvalid;

  /// Label for recordTextInvalid
  ///
  /// In en, this message translates to:
  /// **'Invalid format. Use a description, + or -, and a non-zero value (up to 4 decimal places), e.g. Lunch-120; Salary+30000. No data was saved.'**
  String get recordTextInvalid;

  /// Label for pointRecordTextInvalid
  ///
  /// In en, this message translates to:
  /// **'Invalid format. Use non-zero whole numbers, e.g. Exercise+10; Late-2. Check every entry; no data was saved.'**
  String get pointRecordTextInvalid;

  /// Read-only notice when the Device plan is inactive
  ///
  /// In en, this message translates to:
  /// **'Device plan inactive. You can only view or delete data. Subscribe and ask an administrator to activate it.'**
  String get localSubscriptionRequiredForChanges;

  /// Label for an unlimited local-plan quota
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get quotaNotLimited;

  /// What happens to device editing after the paid plan expires
  ///
  /// In en, this message translates to:
  /// **'When your paid plan ends, you can still add or edit device data under an applicable free device plan.'**
  String get subscriptionLocalPaidExpiryFallback;

  /// Local storage is selected without an active Device plan
  ///
  /// In en, this message translates to:
  /// **'Current storage: This device (no active Device plan)'**
  String get subscriptionCurrentLocalInactive;

  /// Local storage is temporarily available during a no-limit promotion
  ///
  /// In en, this message translates to:
  /// **'Current storage: This device (promotion access)'**
  String get subscriptionCurrentLocalPromotion;

  /// Notice shown when promotion access allows local storage without an active Device plan
  ///
  /// In en, this message translates to:
  /// **'Temporarily available during the promotion. Without an active Device plan, only viewing and deletion remain after it ends.'**
  String get dataStorageLocalPromotionNoSubscription;

  /// Shown when the remote account no longer exists or its session is invalid
  ///
  /// In en, this message translates to:
  /// **'This account was deleted or the session has expired. Please sign in again.'**
  String get accountNoLongerAvailable;

  /// Label for accessDenied
  ///
  /// In en, this message translates to:
  /// **'Access denied'**
  String get accessDenied;

  /// Label for activityName
  ///
  /// In en, this message translates to:
  /// **'Activity name'**
  String get activityName;

  /// Label for add
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// Label for ageMax
  ///
  /// In en, this message translates to:
  /// **'Max Age'**
  String get ageMax;

  /// Label for ageMin
  ///
  /// In en, this message translates to:
  /// **'Min. Age'**
  String get ageMin;

  /// Label for AI
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get ai;

  /// Shown when alarm settings cannot be saved
  ///
  /// In en, this message translates to:
  /// **'Could not update the reminder. Please try again later'**
  String get alarmUpdateFailed;

  /// Shown when alarm settings are saved but device notifications cannot be updated
  ///
  /// In en, this message translates to:
  /// **'Reminder settings were saved, but notifications could not be updated on this device.'**
  String get alarmSettingsSavedDeviceNotUpdated;

  /// Title of the calendar reminder settings dialog
  ///
  /// In en, this message translates to:
  /// **'Event reminders'**
  String get alarmDialogTitle;

  /// Explicit option for an event with no reminders
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get alarmNoReminder;

  /// Retry updating device notifications without saving settings again
  ///
  /// In en, this message translates to:
  /// **'Retry notifications'**
  String get alarmRetryDeviceUpdate;

  /// Label for allCities
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get allCities;

  /// Label for alreadyStarted
  ///
  /// In en, this message translates to:
  /// **'Already started'**
  String get alreadyStarted;

  /// Amount column title
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get amountLabel;

  /// Label for answerExample
  ///
  /// In en, this message translates to:
  /// **'Answer example'**
  String get answerExample;

  /// Label for answerHere
  ///
  /// In en, this message translates to:
  /// **'Answer here'**
  String get answerHere;

  /// Label for answerOptions
  ///
  /// In en, this message translates to:
  /// **'Answer options'**
  String get answerOptions;

  /// Label for answerOptionsHint
  ///
  /// In en, this message translates to:
  /// **'Separate options with commas'**
  String get answerOptionsHint;

  /// Label for app title
  ///
  /// In en, this message translates to:
  /// **'Life Pilot'**
  String get appTitle;

  /// Label for ask administrator
  ///
  /// In en, this message translates to:
  /// **'Ask the administrator'**
  String get askAdministrator;

  /// Label for ask administrator description
  ///
  /// In en, this message translates to:
  /// **'Open your email app and send a request. The administrator will reply after handling it.'**
  String get askAdministratorDescription;

  /// Label for back
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Label for blocklyEditor
  ///
  /// In en, this message translates to:
  /// **'Blockly Editor'**
  String get blocklyEditor;

  /// Label for scratchToolbox
  ///
  /// In en, this message translates to:
  /// **'Block toolbox'**
  String get scratchToolbox;

  /// Label for scratchDraft
  ///
  /// In en, this message translates to:
  /// **'Command draft'**
  String get scratchDraft;

  /// Label for scratchTryRun
  ///
  /// In en, this message translates to:
  /// **'Try run'**
  String get scratchTryRun;

  /// Label for scratchBackToBoard
  ///
  /// In en, this message translates to:
  /// **'Back to board'**
  String get scratchBackToBoard;

  /// Label for scratchClearDraft
  ///
  /// In en, this message translates to:
  /// **'Clear draft'**
  String get scratchClearDraft;

  /// Label for scratchClearConfirmation
  ///
  /// In en, this message translates to:
  /// **'Clear the commands you’ve arranged? The board and score won’t change.'**
  String get scratchClearConfirmation;

  /// Label for scratchPreparing
  ///
  /// In en, this message translates to:
  /// **'Preparing commands…'**
  String get scratchPreparing;

  /// Label for scratchRunning
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get scratchRunning;

  /// Label for scratchRunFailed
  ///
  /// In en, this message translates to:
  /// **'Couldn’t run the commands. Your draft is still here.'**
  String get scratchRunFailed;

  /// Label for cancel
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Label for cancelAlarm
  ///
  /// In en, this message translates to:
  /// **'Cancel alarm'**
  String get cancelAlarm;

  /// Label for captureScreen
  ///
  /// In en, this message translates to:
  /// **'Capture screen'**
  String get captureScreen;

  /// Label for categoryLabel
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// Label for check
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get check;

  /// Label for checkPath
  ///
  /// In en, this message translates to:
  /// **'Check the path'**
  String get checkPath;

  /// Label for choosePhoto
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get choosePhoto;

  /// Label for clear
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// Label for clickHereToSeeMore
  ///
  /// In en, this message translates to:
  /// **'See more...'**
  String get clickHereToSeeMore;

  /// Label for close
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// Label for maximizeWindow
  ///
  /// In en, this message translates to:
  /// **'Maximize window'**
  String get maximizeWindow;

  /// Label for restoreWindow
  ///
  /// In en, this message translates to:
  /// **'Restore window'**
  String get restoreWindow;

  /// Label for resizeWindow
  ///
  /// In en, this message translates to:
  /// **'Drag to resize the window'**
  String get resizeWindow;

  /// Label for expandSection
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get expandSection;

  /// Label for collapseSection
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapseSection;

  /// Label for addAccountingDetail
  ///
  /// In en, this message translates to:
  /// **'Add accounting entry'**
  String get addAccountingDetail;

  /// Label for addPointDetail
  ///
  /// In en, this message translates to:
  /// **'Add points entry'**
  String get addPointDetail;

  /// Action for completing a schedule and recording its review
  ///
  /// In en, this message translates to:
  /// **'Complete & review'**
  String get completeAndReview;

  /// Label for confirm
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Label for confirmDelete
  ///
  /// In en, this message translates to:
  /// **'Confirm delete?'**
  String get confirmDelete;

  /// No description provided for @congratulationsScore.
  ///
  /// In en, this message translates to:
  /// **'Congratulations! Score: {score}'**
  String congratulationsScore(num score);

  /// Label for continuing an action
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// Label for continueLevel
  ///
  /// In en, this message translates to:
  /// **'Continue level {level}'**
  String continueLevel(int level);

  /// Label for correctAnswer
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get correctAnswer;

  /// Label for correct answer
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get gameAnswerCorrect;

  /// Label for incorrect answer
  ///
  /// In en, this message translates to:
  /// **'Take another look'**
  String get gameAnswerIncorrect;

  /// Answer selected this round
  ///
  /// In en, this message translates to:
  /// **'Your answer: {answer}'**
  String gameAnswerSelected(String answer);

  /// Label for coverPhotoOptional
  ///
  /// In en, this message translates to:
  /// **'Cover photo (optional)'**
  String get coverPhotoOptional;

  /// Label for create
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// Label for dataCleanupAction
  ///
  /// In en, this message translates to:
  /// **'Review and choose excess or all data'**
  String get dataCleanupAction;

  /// Label for dataCleanupByDate
  ///
  /// In en, this message translates to:
  /// **'Clean up personal data by date'**
  String get dataCleanupByDate;

  /// Label for dataCleanupChooseModules
  ///
  /// In en, this message translates to:
  /// **'Choose modules to clean up'**
  String get dataCleanupChooseModules;

  /// Label for dataCleanupRemindersFailed
  ///
  /// In en, this message translates to:
  /// **'Some reminders could not be removed from this device.'**
  String get dataCleanupRemindersFailed;

  /// Label for ledgerCurrencySaveFailed
  ///
  /// In en, this message translates to:
  /// **'Could not change the account currency.'**
  String get ledgerCurrencySaveFailed;

  /// Label for ledgerCurrencyRefreshFailed
  ///
  /// In en, this message translates to:
  /// **'Currency saved, but the account summary could not be refreshed.'**
  String get ledgerCurrencyRefreshFailed;

  /// Account changes were saved but the account list could not be refreshed
  ///
  /// In en, this message translates to:
  /// **'Account saved, but the list could not be refreshed. Please retry loading it.'**
  String get ledgerIdentityRefreshFailed;

  /// Explains that the overview currency setting does not convert existing entries
  ///
  /// In en, this message translates to:
  /// **'Changing the main currency does not convert amounts or change currencies on existing entries.'**
  String get ledgerAccountCurrencyHistory;

  /// Label for dataCleanupRefreshFailed
  ///
  /// In en, this message translates to:
  /// **'Data was deleted, but the affected views could not be refreshed.'**
  String get dataCleanupRefreshFailed;

  /// Label for ledgerAccountCreated
  ///
  /// In en, this message translates to:
  /// **'Account created'**
  String get ledgerAccountCreated;

  /// Label for dataCleanupGameHistory
  ///
  /// In en, this message translates to:
  /// **'Game history'**
  String get dataCleanupGameHistory;

  /// Label for dataCleanupGameProgressWarning
  ///
  /// In en, this message translates to:
  /// **'Removing game history may affect level progress.'**
  String get dataCleanupGameProgressWarning;

  /// Label for dataCleanupDateNothing
  ///
  /// In en, this message translates to:
  /// **'No data matches this date.'**
  String get dataCleanupDateNothing;

  /// Date cleanup review: dataCleanupBeforeDate
  ///
  /// In en, this message translates to:
  /// **'Before (cutoff date)'**
  String get dataCleanupBeforeDate;

  /// Read failure before date cleanup was confirmed
  ///
  /// In en, this message translates to:
  /// **'Could not load the preview. No data was deleted.'**
  String get dataCleanupPreviewFailed;

  /// Date cleanup review: dataCleanupRecordsRemoved
  ///
  /// In en, this message translates to:
  /// **'Records to remove'**
  String get dataCleanupRecordsRemoved;

  /// Date cleanup review: dataCleanupMonthlyRollups
  ///
  /// In en, this message translates to:
  /// **'Monthly totals to create or update'**
  String get dataCleanupMonthlyRollups;

  /// Date cleanup review: dataCleanupMonthlyRollupHint
  ///
  /// In en, this message translates to:
  /// **'For cleaned ledgers, only the monthly net per account and currency is kept.'**
  String get dataCleanupMonthlyRollupHint;

  /// Date cleanup review: dataCleanupCutoffExcluded
  ///
  /// In en, this message translates to:
  /// **'The cutoff day is not included.'**
  String get dataCleanupCutoffExcluded;

  /// Date cleanup review: dataCleanupIrreversible
  ///
  /// In en, this message translates to:
  /// **'Deletion cannot be undone.'**
  String get dataCleanupIrreversible;

  /// No description provided for @dataCleanupDateDone.
  ///
  /// In en, this message translates to:
  /// **'Reduced {reclaimed} records and kept or updated {monthly} monthly totals.'**
  String dataCleanupDateDone(int reclaimed, int monthly);

  /// Label for dataCleanupDateChanged
  ///
  /// In en, this message translates to:
  /// **'Data changed. Preview again before confirming.'**
  String get dataCleanupDateChanged;

  /// Label for dataCleanupDateUnavailable
  ///
  /// In en, this message translates to:
  /// **'Cloud date cleanup is not available yet.'**
  String get dataCleanupDateUnavailable;

  /// Label for dataCleanupAll
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get dataCleanupAll;

  /// Label for dataCleanupAllConfirm
  ///
  /// In en, this message translates to:
  /// **'Delete all personal data in the selected storage? This cannot be undone.'**
  String get dataCleanupAllConfirm;

  /// Label for dataCleanupConfirmTitle
  ///
  /// In en, this message translates to:
  /// **'Confirm deletion'**
  String get dataCleanupConfirmTitle;

  /// Label for dataCleanupExcess
  ///
  /// In en, this message translates to:
  /// **'Remove excess'**
  String get dataCleanupExcess;

  /// Label for dataCleanupExcessConfirm
  ///
  /// In en, this message translates to:
  /// **'Delete only records above the current allowance? This cannot be undone.'**
  String get dataCleanupExcessConfirm;

  /// Label for dataCleanupFailed
  ///
  /// In en, this message translates to:
  /// **'Data cleanup failed'**
  String get dataCleanupFailed;

  /// Label for dataCleanupNoOverage
  ///
  /// In en, this message translates to:
  /// **'No cloud data currently exceeds the allowance.'**
  String get dataCleanupNoOverage;

  /// Label for dataCleanupSuccess
  ///
  /// In en, this message translates to:
  /// **'Data cleanup completed'**
  String get dataCleanupSuccess;

  /// Label for dataCleanupTargetEmail
  ///
  /// In en, this message translates to:
  /// **'User email (blank means yourself)'**
  String get dataCleanupTargetEmail;

  /// Label for dataCleanupTitle
  ///
  /// In en, this message translates to:
  /// **'Data cleanup'**
  String get dataCleanupTitle;

  /// Label for dataClearLocalAction
  ///
  /// In en, this message translates to:
  /// **'Clear device data'**
  String get dataClearLocalAction;

  /// Label for dataClearLocalConfirm
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes all personal data on this device and cannot be undone. You can then try switching to cloud storage. Continue?'**
  String get dataClearLocalConfirm;

  /// Label for dataClearLocalFailed
  ///
  /// In en, this message translates to:
  /// **'Could not clear device data. Try again later.'**
  String get dataClearLocalFailed;

  /// Label for dataClearLocalSuccess
  ///
  /// In en, this message translates to:
  /// **'Device data cleared'**
  String get dataClearLocalSuccess;

  /// Label for dataClearLocalTitle
  ///
  /// In en, this message translates to:
  /// **'Clear device data'**
  String get dataClearLocalTitle;

  /// Label for dataMoveToLocal
  ///
  /// In en, this message translates to:
  /// **'Move cloud data to this device'**
  String get dataMoveToLocal;

  /// Label for dataMoveToLocalConfirm
  ///
  /// In en, this message translates to:
  /// **'Cloud data will be copied and verified before it is removed from the cloud. It will then be visible only on this device, browser, and browser profile. It will not automatically appear elsewhere, and removing the app or clearing site data may permanently delete it. Continue?'**
  String get dataMoveToLocalConfirm;

  /// Label for dataMoveToLocalFailed
  ///
  /// In en, this message translates to:
  /// **'Some data could not be moved. Cloud originals were retained.'**
  String get dataMoveToLocalFailed;

  /// Label for dataMoveToLocalSuccess
  ///
  /// In en, this message translates to:
  /// **'Cloud data was moved to this device.'**
  String get dataMoveToLocalSuccess;

  /// Label for dateClear
  ///
  /// In en, this message translates to:
  /// **'Date clear'**
  String get dateClear;

  /// Unit label for days
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get days;

  /// Label for delete
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// Label for deleteError
  ///
  /// In en, this message translates to:
  /// **'Delete failed'**
  String get deleteError;

  /// Label for ledgerRecordDeleted
  ///
  /// In en, this message translates to:
  /// **'Record deleted.'**
  String get ledgerRecordDeleted;

  /// No description provided for @deleteNumberedItem.
  ///
  /// In en, this message translates to:
  /// **'Delete item {number}, {name}?'**
  String deleteNumberedItem(int number, String name);

  /// Label for deleteOk
  ///
  /// In en, this message translates to:
  /// **'✅ Deletion completed'**
  String get deleteOk;

  /// Label for description
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// Button that discards unsaved form changes
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get discardChanges;

  /// Label for dislike
  ///
  /// In en, this message translates to:
  /// **'Dislike'**
  String get dislike;

  /// Label for downloaded
  ///
  /// In en, this message translates to:
  /// **'✅ Downloaded'**
  String get downloaded;

  /// Label for edit
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Label for email
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// Label for register error
  ///
  /// In en, this message translates to:
  /// **'Email already in uUse.'**
  String get emailAlreadyInUse;

  /// Label for login error
  ///
  /// In en, this message translates to:
  /// **'Email not confirmed'**
  String get emailNotConfirmed;

  /// Email verification rate limit error
  ///
  /// In en, this message translates to:
  /// **'Too many verification emails have been requested. Please try again later.'**
  String get emailRateLimitExceeded;

  /// Label for endDate
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get endDate;

  /// Label for endsToday
  ///
  /// In en, this message translates to:
  /// **'Already started, ends today'**
  String get endsToday;

  /// Label for endTime
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get endTime;

  /// Label for englishRpgAdventureTitle
  ///
  /// In en, this message translates to:
  /// **'English RPG Adventure'**
  String get englishRpgAdventureTitle;

  /// Label for enterAnswer
  ///
  /// In en, this message translates to:
  /// **'Enter your answer'**
  String get enterAnswer;

  /// Label for excelColumnHeaderActivityName
  ///
  /// In en, this message translates to:
  /// **'Activity name_______________________'**
  String get excelColumnHeaderActivityName;

  /// Label for excelColumnHeaderAgeMax
  ///
  /// In en, this message translates to:
  /// **'Max Age'**
  String get excelColumnHeaderAgeMax;

  /// Label for excelColumnHeaderAgeMin
  ///
  /// In en, this message translates to:
  /// **'Min. Age'**
  String get excelColumnHeaderAgeMin;

  /// Label for excelColumnHeaderDescription
  ///
  /// In en, this message translates to:
  /// **'Description______'**
  String get excelColumnHeaderDescription;

  /// Label for excelColumnHeaderEndDate
  ///
  /// In en, this message translates to:
  /// **'End Date__'**
  String get excelColumnHeaderEndDate;

  /// Label for excelColumnHeaderEndTime
  ///
  /// In en, this message translates to:
  /// **'End Time'**
  String get excelColumnHeaderEndTime;

  /// Label for excelColumnHeaderFee
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get excelColumnHeaderFee;

  /// Label for excelColumnHeaderId
  ///
  /// In en, this message translates to:
  /// **'Activity id_______________________'**
  String get excelColumnHeaderId;

  /// Label for excelColumnHeaderIsFree
  ///
  /// In en, this message translates to:
  /// **'Free ?'**
  String get excelColumnHeaderIsFree;

  /// Label for excelColumnHeaderIsOutdoor
  ///
  /// In en, this message translates to:
  /// **'Outdoor ?'**
  String get excelColumnHeaderIsOutdoor;

  /// Label for excelColumnHeaderKeywords
  ///
  /// In en, this message translates to:
  /// **'Keywords_______________________'**
  String get excelColumnHeaderKeywords;

  /// Label for excelColumnHeaderMasterUrl
  ///
  /// In en, this message translates to:
  /// **'Activity url_______________________'**
  String get excelColumnHeaderMasterUrl;

  /// Label for excelColumnHeaderPriceMax
  ///
  /// In en, this message translates to:
  /// **'Max Price'**
  String get excelColumnHeaderPriceMax;

  /// Label for excelColumnHeaderPriceMin
  ///
  /// In en, this message translates to:
  /// **'Min. Price'**
  String get excelColumnHeaderPriceMin;

  /// Label for excelColumnHeaderSponsor
  ///
  /// In en, this message translates to:
  /// **'Sponsor'**
  String get excelColumnHeaderSponsor;

  /// Label for excelColumnHeaderStartDate
  ///
  /// In en, this message translates to:
  /// **'Start Date__'**
  String get excelColumnHeaderStartDate;

  /// Label for excelColumnHeaderStartTime
  ///
  /// In en, this message translates to:
  /// **'Start Time'**
  String get excelColumnHeaderStartTime;

  /// Shown when an external website or map cannot be opened
  ///
  /// In en, this message translates to:
  /// **'Could not open the link. Please try again later'**
  String get externalLinkOpenFailed;

  /// Label for fee
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get fee;

  /// Label for free
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// Label for go
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get go;

  /// Title of the calendar month and year picker
  ///
  /// In en, this message translates to:
  /// **'Choose month and year'**
  String get calendarChooseMonth;

  /// Move the month picker to the previous year
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get calendarPreviousYear;

  /// Move the month picker to the next year
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get calendarNextYear;

  /// Marks the month open behind the picker
  ///
  /// In en, this message translates to:
  /// **'Viewing'**
  String get calendarBrowsingMonth;

  /// Marks the current month in the picker
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get calendarThisMonth;

  /// Select the current month without submitting the picker
  ///
  /// In en, this message translates to:
  /// **'Back to this month'**
  String get calendarBackToThisMonth;

  /// Label for hint
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hint;

  /// Label for indoor
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get indoor;

  /// Label for email error
  ///
  /// In en, this message translates to:
  /// **'Account format error'**
  String get invalidEmail;

  /// Label for isFree
  ///
  /// In en, this message translates to:
  /// **'Free ?'**
  String get isFree;

  /// Label for isOutdoor
  ///
  /// In en, this message translates to:
  /// **'Outdoor ?'**
  String get isOutdoor;

  /// Label for keywords
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get keywords;

  /// Label for like
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get like;

  /// Label for loading
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// Label for loadingSections
  ///
  /// In en, this message translates to:
  /// **'Loading sections...'**
  String get loadingSections;

  /// Label for manualEntry
  ///
  /// In en, this message translates to:
  /// **'Manual entry'**
  String get manualEntry;

  /// Label for masterUrl
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get masterUrl;

  /// Title of the draft place and link section
  ///
  /// In en, this message translates to:
  /// **'Place & link'**
  String get eventPlaceLink;

  /// Entry for a draft without a place or link
  ///
  /// In en, this message translates to:
  /// **'Add place or link'**
  String get eventPlaceLinkAdd;

  /// Summary for a link without a displayable domain
  ///
  /// In en, this message translates to:
  /// **'Link added'**
  String get eventPlaceLinkSet;

  /// Clear draft city and address only
  ///
  /// In en, this message translates to:
  /// **'Clear address'**
  String get eventPlaceLinkClearAddress;

  /// Clear the draft's link only
  ///
  /// In en, this message translates to:
  /// **'Clear link'**
  String get eventPlaceLinkClearLink;

  /// Nonblocking format feedback that preserves the user's original link
  ///
  /// In en, this message translates to:
  /// **'Link format not recognized. The original text is kept.'**
  String get eventPlaceLinkUnrecognized;

  /// Label for month
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// Tooltip for additional actions
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreActions;

  /// Label for login error
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Check your network and try again.'**
  String get networkError;

  /// Label for verifying account
  ///
  /// In en, this message translates to:
  /// **'Verifying your account…'**
  String get verifyingAccount;

  /// Label for admin pricing delete check failed
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm whether this plan can be deleted. Please retry.'**
  String get adminPricingDeleteCheckFailed;

  /// Label for account verification failed
  ///
  /// In en, this message translates to:
  /// **'Unable to verify your account right now. Please retry.'**
  String get accountVerificationFailed;

  /// Label for subscription load failed
  ///
  /// In en, this message translates to:
  /// **'Unable to load your plan details. Please retry.'**
  String get subscriptionLoadFailed;

  /// Label for next
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// Next available one-hour schedule window
  ///
  /// In en, this message translates to:
  /// **'No schedule today from {startTime} to {endTime}'**
  String nextFreeHour(String startTime, String endTime);

  /// Label for nextMonth
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// Label for noData
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get noData;

  /// Label for email error
  ///
  /// In en, this message translates to:
  /// **'Please enter your email address.'**
  String get noEmailError;

  /// Label for noInfoAvailable
  ///
  /// In en, this message translates to:
  /// **'No information available.'**
  String get noInfoAvailable;

  /// Label for noPipes
  ///
  /// In en, this message translates to:
  /// **'No pipes'**
  String get noPipes;

  /// Label for notFilled
  ///
  /// In en, this message translates to:
  /// **'Not filled in yet'**
  String get notFilled;

  /// Label for notSupportUpload
  ///
  /// In en, this message translates to:
  /// **'⚠️ Not support upload'**
  String get notSupportUpload;

  /// Label for ongoingUntil
  ///
  /// In en, this message translates to:
  /// **'Ongoing until {date}'**
  String ongoingUntil(String date);

  /// Label for openChatGPT
  ///
  /// In en, this message translates to:
  /// **'Open ChatGPT'**
  String get openChatGPT;

  /// Label for outdoor
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get outdoor;

  /// Label for parsing
  ///
  /// In en, this message translates to:
  /// **'Parsing'**
  String get parsing;

  /// Label for pay
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get pay;

  /// Label for postText
  ///
  /// In en, this message translates to:
  /// **'Post the full text'**
  String get postText;

  /// Label for previous
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// Label for previousMonth
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @priceEarningsRatio.
  ///
  /// In en, this message translates to:
  /// **'P/E: {value}'**
  String priceEarningsRatio(String value);

  /// Label for priceMax
  ///
  /// In en, this message translates to:
  /// **'Max Price'**
  String get priceMax;

  /// Label for priceMin
  ///
  /// In en, this message translates to:
  /// **'Min. Price'**
  String get priceMin;

  /// Label for published content delete admin only
  ///
  /// In en, this message translates to:
  /// **'Published content can only be deleted by an administrator. You can edit it; after saving, it returns to pending review.'**
  String get publishedContentDeleteAdminOnly;

  /// Message shown when deleting previously published content
  ///
  /// In en, this message translates to:
  /// **'This content was previously published and can only be deleted by an administrator. You can still edit and resubmit it for review.'**
  String get previouslyPublishedContentDeleteAdminOnly;

  /// Message shown when recommendation submission permission is missing
  ///
  /// In en, this message translates to:
  /// **'This account does not currently have submission write access. Please contact the administrator to update the submission permissions.'**
  String get submissionPermissionDenied;

  /// Label for published submission
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get publishedSubmission;

  /// Label for published submission tooltip
  ///
  /// In en, this message translates to:
  /// **'This information is public and can be viewed by everyone.'**
  String get publishedSubmissionTooltip;

  /// Registration success message
  ///
  /// In en, this message translates to:
  /// **'Registration successful.'**
  String get registrationSuccessful;

  /// No description provided for @relativeStrengthIndex.
  ///
  /// In en, this message translates to:
  /// **'RSI: {value}'**
  String relativeStrengthIndex(String value);

  /// Label for repeatOptions
  ///
  /// In en, this message translates to:
  /// **'Repeat times'**
  String get repeatOptions;

  /// Label for repeatOptionsEvery
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get repeatOptionsEvery;

  /// Label for repeatOptionsEveryDay
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get repeatOptionsEveryDay;

  /// Label for repeatOptionsEveryMonth
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get repeatOptionsEveryMonth;

  /// Label for repeatOptionsEveryTwoMonths
  ///
  /// In en, this message translates to:
  /// **'Every two months'**
  String get repeatOptionsEveryTwoMonths;

  /// Label for repeatOptionsEveryTwoWeeks
  ///
  /// In en, this message translates to:
  /// **'Every two weeks'**
  String get repeatOptionsEveryTwoWeeks;

  /// Label for repeatOptionsEveryWeek
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get repeatOptionsEveryWeek;

  /// Label for repeatOptionsEveryYear
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get repeatOptionsEveryYear;

  /// Label for repeatOptionsOnce
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get repeatOptionsOnce;

  /// Title for calendar recurrence settings
  ///
  /// In en, this message translates to:
  /// **'Repeat schedule'**
  String get calendarRepeatSettings;

  /// Calendar recurrence option for a single non-repeating event
  ///
  /// In en, this message translates to:
  /// **'Does not repeat'**
  String get calendarRepeatNone;

  /// Label for replacePhoto
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replacePhoto;

  /// Label for requiredField
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get requiredField;

  /// Label for restart
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// Restart the current game level from its initial board
  ///
  /// In en, this message translates to:
  /// **'Replay this level'**
  String get replayGameLevel;

  /// Retry button label
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// Label for review
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// Label for save
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Label for scrambledWords
  ///
  /// In en, this message translates to:
  /// **'Words to rearrange'**
  String get scrambledWords;

  /// Hint identifying a vertically scrollable list area
  ///
  /// In en, this message translates to:
  /// **'Scroll within this area'**
  String get scrollThisArea;

  /// Label for search
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// Label for searchKeywords
  ///
  /// In en, this message translates to:
  /// **'Keyword (comma separated)'**
  String get searchKeywords;

  /// Recommendation discovery search controls
  ///
  /// In en, this message translates to:
  /// **'Search by name or keyword'**
  String get recommendationEasySearchHint;

  /// Recommendation discovery search controls
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get recommendationAnyDate;

  /// Clear discovery filters without changing submission view
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get recommendationClearDiscovery;

  /// Title of the collapsible discovery search panel
  ///
  /// In en, this message translates to:
  /// **'Search and filters'**
  String get recommendationSearchAndFilters;

  /// Collapse the recommendation filters without changing them
  ///
  /// In en, this message translates to:
  /// **'View results'**
  String get recommendationViewResults;

  /// Header action to collapse the expanded search panel
  ///
  /// In en, this message translates to:
  /// **'Hide filters'**
  String get recommendationCollapseFilters;

  /// Reopen the search panel from an empty result without clearing filters
  ///
  /// In en, this message translates to:
  /// **'Adjust filters'**
  String get adjustSearchFilters;

  /// Accessible label for the number of applied search filters, not the number of results
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 filter applied} other{{count} filters applied}}'**
  String activeSearchFilterCount(int count);

  /// Expand the additional price, venue and age filters
  ///
  /// In en, this message translates to:
  /// **'More filters'**
  String get recommendationMoreFilters;

  /// Search field label in the recommendation city picker
  ///
  /// In en, this message translates to:
  /// **'Search cities'**
  String get recommendationCitySearch;

  /// Apply the selected cities to the result list
  ///
  /// In en, this message translates to:
  /// **'Apply: all cities'**
  String get applyEventCities;

  /// Apply the chosen cities, showing how many are selected
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Apply 1 city} other{Apply {count} cities}}'**
  String applySelectedEventCities(int count);

  /// Explain multiple city selection and explicit apply
  ///
  /// In en, this message translates to:
  /// **'Select one or more cities. Apply to update the list.'**
  String get eventCitiesSelectionHint;

  /// Empty result in the recommendation city picker, which searches only loaded cities
  ///
  /// In en, this message translates to:
  /// **'No matches in the currently loaded cities.'**
  String get recommendationNoMatchingCities;

  /// Unknown prices and venue types remain visible when quick filters are active
  ///
  /// In en, this message translates to:
  /// **'Listings with unmarked prices, venue types, or ages still appear. Check the original site before you go.'**
  String get recommendationUnmarkedFilterHint;

  /// Open the family discovery age filter
  ///
  /// In en, this message translates to:
  /// **'Ages'**
  String get recommendationChooseAge;

  /// Remove the age restriction for discovery
  ///
  /// In en, this message translates to:
  /// **'Any age'**
  String get recommendationAnyAge;

  /// Age band for the discovery filter
  ///
  /// In en, this message translates to:
  /// **'Ages {min}–{max}'**
  String recommendationAgeRange(int min, int max);

  /// Recommendation badge when suitable ages are not specified
  ///
  /// In en, this message translates to:
  /// **'Age not listed'**
  String get recommendationAgeUnmarked;

  /// Recommendation card badge when price is unmarked
  ///
  /// In en, this message translates to:
  /// **'Price not listed'**
  String get recommendationPriceUnmarked;

  /// Recommendation card badge when venue type is unmarked
  ///
  /// In en, this message translates to:
  /// **'Indoor or outdoor not listed'**
  String get recommendationVenueUnmarked;

  /// No loaded recommendations match while more pages are available
  ///
  /// In en, this message translates to:
  /// **'No matches in the recommendations loaded so far. Load more or change your filters.'**
  String get recommendationLoadedNoMatches;

  /// Recommendation discovery search controls
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get recommendationCustomDates;

  /// Label for secondaryCategoryLabel
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get secondaryCategoryLabel;

  /// Label for setAlarm
  ///
  /// In en, this message translates to:
  /// **'Set alarm'**
  String get setAlarm;

  /// Label for setAlarmCompleted
  ///
  /// In en, this message translates to:
  /// **'✅ Set alarm completed'**
  String get setAlarmCompleted;

  /// Label for speak
  ///
  /// In en, this message translates to:
  /// **'Voice input'**
  String get speak;

  /// Label for speakingText
  ///
  /// In en, this message translates to:
  /// **'Play audio'**
  String get speakingText;

  /// Tooltip for controls that play spoken audio when pressed
  ///
  /// In en, this message translates to:
  /// **'Press to play audio'**
  String get pressToPlayAudio;

  /// Label for gameInstructions
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get gameInstructions;

  /// Label for gameInstructionsGeneral
  ///
  /// In en, this message translates to:
  /// **'Follow the prompts to complete the question. Use the speaker to play audio. Tap the microphone to start speaking and tap again to finish. Drag movable blocks to their targets, then check or submit after answering.'**
  String get gameInstructionsGeneral;

  /// Label for gameInstructionsGrammar
  ///
  /// In en, this message translates to:
  /// **'Complete the sentence with the correct grammar.'**
  String get gameInstructionsGrammar;

  /// Label for gameInstructionsSentence
  ///
  /// In en, this message translates to:
  /// **'Put the words in the correct order.'**
  String get gameInstructionsSentence;

  /// Label for gameInstructionsSpeaking
  ///
  /// In en, this message translates to:
  /// **'Say the phrase shown on the screen.'**
  String get gameInstructionsSpeaking;

  /// Label for gameInstructionsTranslation
  ///
  /// In en, this message translates to:
  /// **'Choose the translation that matches the prompt.'**
  String get gameInstructionsTranslation;

  /// Label for gameInstructionsSocial
  ///
  /// In en, this message translates to:
  /// **'Choose the best response for the situation.'**
  String get gameInstructionsSocial;

  /// Label for gameInstructionsWordSearch
  ///
  /// In en, this message translates to:
  /// **'Find the letters of the answer in order.'**
  String get gameInstructionsWordSearch;

  /// Label for gameInstructionsPuzzleMap
  ///
  /// In en, this message translates to:
  /// **'Reassemble the map.'**
  String get gameInstructionsPuzzleMap;

  /// Label for gameInstructionsMonomino
  ///
  /// In en, this message translates to:
  /// **'Guide the character to the goal with arrows.'**
  String get gameInstructionsMonomino;

  /// Label for gameInstructionsPolyomino
  ///
  /// In en, this message translates to:
  /// **'Connect the path with the blocks.'**
  String get gameInstructionsPolyomino;

  /// Label for gameInstructionsScratch
  ///
  /// In en, this message translates to:
  /// **'Reach the treasure without hitting obstacles.'**
  String get gameInstructionsScratch;

  /// Label for gameInstructionsScratchMaze
  ///
  /// In en, this message translates to:
  /// **'Guide the character through the maze to the treasure.'**
  String get gameInstructionsScratchMaze;

  /// Label for gameInstructionsMarioTranslation
  ///
  /// In en, this message translates to:
  /// **'Collect the words that complete the translation.'**
  String get gameInstructionsMarioTranslation;

  /// Label for gameHelpGoal
  ///
  /// In en, this message translates to:
  /// **'Level goal'**
  String get gameHelpGoal;

  /// Label for gameHelpControls
  ///
  /// In en, this message translates to:
  /// **'Controls'**
  String get gameHelpControls;

  /// Label for gameHelpTips
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get gameHelpTips;

  /// Label for gameHelpChoose
  ///
  /// In en, this message translates to:
  /// **'Select an answer'**
  String get gameHelpChoose;

  /// Label for gameHelpArrange
  ///
  /// In en, this message translates to:
  /// **'Drag the word tiles into order'**
  String get gameHelpArrange;

  /// Label for gameHelpLetters
  ///
  /// In en, this message translates to:
  /// **'Tap the letters in order'**
  String get gameHelpLetters;

  /// Label for gameHelpDifficulty
  ///
  /// In en, this message translates to:
  /// **'Select a difficulty'**
  String get gameHelpDifficulty;

  /// Label for gameHelpDrag
  ///
  /// In en, this message translates to:
  /// **'Drag pieces into place'**
  String get gameHelpDrag;

  /// Label for gameHelpRotate
  ///
  /// In en, this message translates to:
  /// **'Tap a block to rotate it'**
  String get gameHelpRotate;

  /// Label for gameHelpBlocks
  ///
  /// In en, this message translates to:
  /// **'Connect command blocks in the editor'**
  String get gameHelpBlocks;

  /// Label for gameHelpRead
  ///
  /// In en, this message translates to:
  /// **'Use the speaker or a text control to listen.'**
  String get gameHelpRead;

  /// Label for gameHelpReadOnDevice
  ///
  /// In en, this message translates to:
  /// **'Use the available audio controls to listen on this device.'**
  String get gameHelpReadOnDevice;

  /// Label for gameHelpNoDeviceVoice
  ///
  /// In en, this message translates to:
  /// **'No suitable voice is currently available on this device. There is no fallback to online audio.'**
  String get gameHelpNoDeviceVoice;

  /// Label for gameHelpResetBoard
  ///
  /// In en, this message translates to:
  /// **'Use the replay button on the game screen to reset the board.'**
  String get gameHelpResetBoard;

  /// Label for gameHelpRerunBlocks
  ///
  /// In en, this message translates to:
  /// **'Choose Try run again to run the commands from the beginning.'**
  String get gameHelpRerunBlocks;

  /// Label for gameHelpMazeStep
  ///
  /// In en, this message translates to:
  /// **'Each direction block moves one cell. Connect blocks or use a repeat block to go farther.'**
  String get gameHelpMazeStep;

  /// Label for gameHelpReplayAfterRound
  ///
  /// In en, this message translates to:
  /// **'Use Replay this level on the results screen.'**
  String get gameHelpReplayAfterRound;

  /// Label for checkOption
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get checkOption;

  /// Label for startSpeaking
  ///
  /// In en, this message translates to:
  /// **'Tap to start speaking'**
  String get startSpeaking;

  /// Label for finishSpeaking
  ///
  /// In en, this message translates to:
  /// **'Tap to finish'**
  String get finishSpeaking;

  /// Label for answerBeforeCheck
  ///
  /// In en, this message translates to:
  /// **'Answer before checking'**
  String get answerBeforeCheck;

  /// Tooltip for selecting an answer
  ///
  /// In en, this message translates to:
  /// **'Select answer'**
  String get selectAnswer;

  /// Label for dragItem
  ///
  /// In en, this message translates to:
  /// **'Drag'**
  String get dragItem;

  /// Label for submitAnswer
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submitAnswer;

  /// Label for difficulty
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// Label for moveLeft
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get moveLeft;

  /// Label for moveRight
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get moveRight;

  /// Label for jump
  ///
  /// In en, this message translates to:
  /// **'Jump'**
  String get jump;

  /// Label for shoot
  ///
  /// In en, this message translates to:
  /// **'Shoot'**
  String get shoot;

  /// Label for speakingTitle
  ///
  /// In en, this message translates to:
  /// **'Speaking'**
  String get speakingTitle;

  /// Label for speakUp
  ///
  /// In en, this message translates to:
  /// **'Speak up'**
  String get speakUp;

  /// Label for sponsor
  ///
  /// In en, this message translates to:
  /// **'Sponsor'**
  String get sponsor;

  /// Label for startDate
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get startDate;

  /// Label for startsInDays
  ///
  /// In en, this message translates to:
  /// **'Starts in {count} days'**
  String startsInDays(int count);

  /// Label for startsToday
  ///
  /// In en, this message translates to:
  /// **'Starts today'**
  String get startsToday;

  /// Label for startsTomorrow
  ///
  /// In en, this message translates to:
  /// **'Starts tomorrow'**
  String get startsTomorrow;

  /// Label for startTime
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get startTime;

  /// Label for statusNotStarted
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get statusNotStarted;

  /// Label for subUrl
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get subUrl;

  /// Label for switchToList
  ///
  /// In en, this message translates to:
  /// **'Switch to list'**
  String get switchToList;

  /// Label for toBeDetermined
  ///
  /// In en, this message translates to:
  /// **'To Be Determined'**
  String get toBeDetermined;

  /// Label for today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// Title for the integrated daily dashboard overview
  ///
  /// In en, this message translates to:
  /// **'Today\'s Life Overview'**
  String get todayLifeOverview;

  /// Label for toggleView
  ///
  /// In en, this message translates to:
  /// **'Toggle View'**
  String get toggleView;

  /// Label for login error
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Please try again later.'**
  String get tooManyRequests;

  /// Total amount of the selected account
  ///
  /// In en, this message translates to:
  /// **'Total Amount'**
  String get totalAmount;

  /// Label for twoOptionsRequired
  ///
  /// In en, this message translates to:
  /// **'Enter at least two answer options'**
  String get twoOptionsRequired;

  /// Label for unableToLoadDocument
  ///
  /// In en, this message translates to:
  /// **'Unable to load this document.'**
  String get unableToLoadDocument;

  /// Label for unknown error
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get unknownError;

  /// Label for unpublished submission
  ///
  /// In en, this message translates to:
  /// **'Not public yet'**
  String get unpublishedSubmission;

  /// Confirmation shown before leaving an edited form
  ///
  /// In en, this message translates to:
  /// **'Your changes have not been saved. Discard them?'**
  String get unsavedChangesPrompt;

  /// Title of the calendar or memory draft exit dialog
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get eventDraftLeaveTitle;

  /// Explains that discarding an editor draft does not change the original record
  ///
  /// In en, this message translates to:
  /// **'Discarding only removes this draft. It does not change the original record.'**
  String get eventDraftLeaveHint;

  /// Continue editing the current calendar or memory draft
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get eventDraftKeepEditing;

  /// Discard only the current calendar or memory draft
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get eventDraftDiscard;

  /// Label for uploadCsv
  ///
  /// In en, this message translates to:
  /// **'Upload Csv'**
  String get uploadExcel;

  /// Label for uploadFailed
  ///
  /// In en, this message translates to:
  /// **'❌ Upload failed'**
  String get uploadFailed;

  /// Label for uploadInProgress
  ///
  /// In en, this message translates to:
  /// **'❌ The previous file upload is still in progress.'**
  String get uploadInProgress;

  /// Label for uploadSuccess
  ///
  /// In en, this message translates to:
  /// **'✅ Upload successful'**
  String get uploadSuccess;

  /// Label for url
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get url;

  /// Label for weekDayFri
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekDayFri;

  /// Label for weekDayMon
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekDayMon;

  /// Label for weekDaySat
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekDaySat;

  /// Label for weekDaySun
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekDaySun;

  /// Label for weekDayThu
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekDayThu;

  /// Label for weekDayTue
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekDayTue;

  /// Label for weekDayWed
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekDayWed;

  /// Label for wordSearchTitle
  ///
  /// In en, this message translates to:
  /// **'Word Search'**
  String get wordSearchTitle;

  /// Label for year
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get year;

  /// Label for account security
  ///
  /// In en, this message translates to:
  /// **'Account security'**
  String get accountSecurity;

  /// Label for admin password help body
  ///
  /// In en, this message translates to:
  /// **'Hello, I cannot sign in to Life Pilot. Please help with my password change.\n\nPlease reply to this email after the request has been handled.'**
  String get adminPasswordHelpBody;

  /// No description provided for @adminPasswordHelpEmailUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The email app could not be opened. Please email {email}.'**
  String adminPasswordHelpEmailUnavailable(String email);

  /// Label for admin password help opened
  ///
  /// In en, this message translates to:
  /// **'Your email app is open. Review the message and send it.'**
  String get adminPasswordHelpOpened;

  /// Label for admin password help subject
  ///
  /// In en, this message translates to:
  /// **'Life Pilot password change request'**
  String get adminPasswordHelpSubject;

  /// Label for admin password reset description
  ///
  /// In en, this message translates to:
  /// **'Enter the requester\'s account email to create a temporary password. Reply to the user and ask them to change it immediately after signing in.'**
  String get adminPasswordResetDescription;

  /// Label for admin password reset failed
  ///
  /// In en, this message translates to:
  /// **'The temporary password could not be created. Try again later.'**
  String get adminPasswordResetFailed;

  /// Label for admin password reset send
  ///
  /// In en, this message translates to:
  /// **'Create temporary password'**
  String get adminPasswordResetSend;

  /// Label for admin password reset title
  ///
  /// In en, this message translates to:
  /// **'Help a user reset their password'**
  String get adminPasswordResetTitle;

  /// Label for admin password reset user email
  ///
  /// In en, this message translates to:
  /// **'User email'**
  String get adminPasswordResetUserEmail;

  /// Label for admin password reset user not found
  ///
  /// In en, this message translates to:
  /// **'No user was found for this email.'**
  String get adminPasswordResetUserNotFound;

  /// Account type for administrator-created users
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get adminAccountCreateAccountType;

  /// Create an approved user without verification email
  ///
  /// In en, this message translates to:
  /// **'Approve and create'**
  String get adminAccountCreateAction;

  /// Administrator account creation duplicate error
  ///
  /// In en, this message translates to:
  /// **'An account already exists for this email. Use password reset instead.'**
  String get adminAccountCreateAlreadyExists;

  /// Administrator account creation failure
  ///
  /// In en, this message translates to:
  /// **'The account could not be created. Try again later.'**
  String get adminAccountCreateFailed;

  /// No description provided for @adminAccountCreateSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Created {email}. Send the temporary password to the user securely.'**
  String adminAccountCreateSuccessful(String email);

  /// Personal account type
  ///
  /// In en, this message translates to:
  /// **'Personal account'**
  String get personalAccountTitle;

  /// Registration email quota fallback title
  ///
  /// In en, this message translates to:
  /// **'Request an account'**
  String get registrationAdminApprovalTitle;

  /// Registration email quota fallback instructions
  ///
  /// In en, this message translates to:
  /// **'No password is needed to register. Enter your email address and submit your request. Once approved and your account is created, the administrator will reply with a temporary password.'**
  String get registrationAdminApprovalDescription;

  /// Open an email draft for administrator approval
  ///
  /// In en, this message translates to:
  /// **'Email administrator'**
  String get registrationAdminApprovalAction;

  /// Administrator account approval email subject
  ///
  /// In en, this message translates to:
  /// **'Life Pilot account request'**
  String get registrationAdminApprovalSubject;

  /// No description provided for @registrationAdminApprovalBody.
  ///
  /// In en, this message translates to:
  /// **'Account type: {accountType}\n\nI have read and accepted the current Privacy Policy and Terms of Service. Please review this request, create the account, and reply to this address with the result.'**
  String registrationAdminApprovalBody(String accountType);

  /// Administrator approval email draft opened
  ///
  /// In en, this message translates to:
  /// **'Email draft opened. Review and send it. Your account has not been created yet; wait for administrator approval.'**
  String get registrationAdminApprovalOpened;

  /// Label for admin temporary password copied
  ///
  /// In en, this message translates to:
  /// **'Temporary password copied.'**
  String get adminTemporaryPasswordCopied;

  /// Label for admin temporary password copy
  ///
  /// In en, this message translates to:
  /// **'Copy temporary password'**
  String get adminTemporaryPasswordCopy;

  /// No description provided for @adminTemporaryPasswordCreated.
  ///
  /// In en, this message translates to:
  /// **'A temporary password was created for {email}.'**
  String adminTemporaryPasswordCreated(String email);

  /// Label for admin temporary password instruction
  ///
  /// In en, this message translates to:
  /// **'Copy and reply with it, then ask the user to change it in Account security immediately after signing in.'**
  String get adminTemporaryPasswordInstruction;

  /// Label for admin temporary password
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get adminTemporaryPasswordLabel;

  /// Label for change password
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// Label for change password failed
  ///
  /// In en, this message translates to:
  /// **'Password update failed. Check your current password and try again.'**
  String get changePasswordFailed;

  /// Label for change password successful
  ///
  /// In en, this message translates to:
  /// **'Your password has been updated.'**
  String get changePasswordSuccessful;

  /// Confirm password field label
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// Label for current password
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// Label for current password incorrect
  ///
  /// In en, this message translates to:
  /// **'The current password is incorrect.'**
  String get currentPasswordIncorrect;

  /// Tooltip for hiding a password
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// Label for login
  ///
  /// In en, this message translates to:
  /// **'  Login  '**
  String get login;

  /// Label for login anonymously
  ///
  /// In en, this message translates to:
  /// **'Guest Login'**
  String get loginAnonymously;

  /// Label for login error
  ///
  /// In en, this message translates to:
  /// **'Login failed. Please try again.'**
  String get loginError;

  /// ==========================================================================
  ///
  /// In en, this message translates to:
  /// **'loginRelated'**
  String get loginRelated;

  /// Label for logout
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// Label for logout confirmation
  ///
  /// In en, this message translates to:
  /// **'Log out of the current account?'**
  String get logoutConfirmation;

  /// Label for logout error
  ///
  /// In en, this message translates to:
  /// **'Logout failed. Please try again.'**
  String get logoutError;

  /// Label for moduleAuthorization
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get moduleAuthorization;

  /// Label for moduleAuthorizationDescription
  ///
  /// In en, this message translates to:
  /// **'Choose the extra features available to a user. Home and the feature menu update together.'**
  String get moduleAuthorizationDescription;

  /// Label for moduleAuthorizationLoadFailed
  ///
  /// In en, this message translates to:
  /// **'Could not load feature access. Check the account or try again.'**
  String get moduleAuthorizationLoadFailed;

  /// Label for moduleAuthorizationNoAccess
  ///
  /// In en, this message translates to:
  /// **'No extra features are enabled.'**
  String get moduleAuthorizationNoAccess;

  /// Label for moduleAuthorizationNotDeployed
  ///
  /// In en, this message translates to:
  /// **'Feature access is not deployed. Run the authorization SQL in Supabase first.'**
  String get moduleAuthorizationNotDeployed;

  /// Label for moduleAuthorizationSaved
  ///
  /// In en, this message translates to:
  /// **'Feature access updated.'**
  String get moduleAuthorizationSaved;

  /// Label for moduleAuthorizationSaveFailed
  ///
  /// In en, this message translates to:
  /// **'Feature access was not updated correctly. Search again and retry.'**
  String get moduleAuthorizationSaveFailed;

  /// Label for moduleAuthorizationSearchFirst
  ///
  /// In en, this message translates to:
  /// **'Enter and search for a user email first.'**
  String get moduleAuthorizationSearchFirst;

  /// Label for moduleAuthorizationUserNotFound
  ///
  /// In en, this message translates to:
  /// **'No user was found for that email address.'**
  String get moduleAuthorizationUserNotFound;

  /// Label for new password
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// Label for password error
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get noPasswordError;

  /// Label for reset password error
  ///
  /// In en, this message translates to:
  /// **'The system cannot find a valid [verification credential], or the credential has expired.'**
  String get noRecoverySession;

  /// Label for password
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// Label for password does not meet policy
  ///
  /// In en, this message translates to:
  /// **'The new password does not meet the security requirements. Add letters, numbers, or symbols and try again.'**
  String get passwordDoesNotMeetPolicy;

  /// Label for password help description
  ///
  /// In en, this message translates to:
  /// **'If you forgot your password, email the administrator, who will reply after processing your request.'**
  String get passwordHelpDescription;

  /// Label for password help title
  ///
  /// In en, this message translates to:
  /// **'Administrator assistance'**
  String get passwordHelpTitle;

  /// Password confirmation mismatch error
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordMismatch;

  /// Label for password must be different
  ///
  /// In en, this message translates to:
  /// **'The new password must be different from the current password.'**
  String get passwordMustBeDifferent;

  /// Label for password reauthentication required
  ///
  /// In en, this message translates to:
  /// **'For security, reset your password through email verification first.'**
  String get passwordReauthenticationRequired;

  /// Label for password recovery choice description
  ///
  /// In en, this message translates to:
  /// **'Reset it yourself using a verification email, or email the administrator for help.'**
  String get passwordRecoveryChoiceDescription;

  /// Label for password recovery choice title
  ///
  /// In en, this message translates to:
  /// **'Choose a reset method'**
  String get passwordRecoveryChoiceTitle;

  /// Message shown after a successful password update
  ///
  /// In en, this message translates to:
  /// **'Password updated. Please sign in with your new password.'**
  String get passwordUpdateSuccessful;

  /// Label for register
  ///
  /// In en, this message translates to:
  /// **'  Register  '**
  String get register;

  /// Label for register error
  ///
  /// In en, this message translates to:
  /// **'Registration failed. Please try again.'**
  String get registerError;

  /// Registration success message when email verification is required
  ///
  /// In en, this message translates to:
  /// **'Registration successful. Please verify your email before signing in.'**
  String get registrationVerificationRequired;

  /// Label for reset by email verification
  ///
  /// In en, this message translates to:
  /// **'Reset by verification email'**
  String get resetByEmailVerification;

  /// Label for reset by email verification description
  ///
  /// In en, this message translates to:
  /// **'We will email you a secure link so you can set a new password.'**
  String get resetByEmailVerificationDescription;

  /// Label for reset password
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPassword;

  /// Password reset email resend countdown
  ///
  /// In en, this message translates to:
  /// **'Retry in {seconds}s'**
  String resetPasswordCooldown(int seconds);

  /// Label for reset password email sent
  ///
  /// In en, this message translates to:
  /// **'Password reset email sent. Please check your inbox.'**
  String get resetPasswordEmail;

  /// Label for reset password error
  ///
  /// In en, this message translates to:
  /// **'Account not found'**
  String get resetPasswordEmailNotFound;

  /// Label for reset password error
  ///
  /// In en, this message translates to:
  /// **'Reset password failed. Please try again.'**
  String get resetPasswordError;

  /// Tooltip for showing a password
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// Label for update password
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get updatePassword;

  /// Label for register error
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get weakPassword;

  /// Label for login error
  ///
  /// In en, this message translates to:
  /// **'User or Password is wrong'**
  String get wrongUserPassword;

  /// Shown when a dashboard section cannot be loaded
  ///
  /// In en, this message translates to:
  /// **'Could not load this information. Please try again later'**
  String get dashboardLoadFailed;

  /// A dashboard card is refreshing while keeping its previous data
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get dashboardUpdatingCard;

  /// A dashboard card retains previous data after a refresh failure
  ///
  /// In en, this message translates to:
  /// **'Update failed. Showing previous data.'**
  String get dashboardShowingPrevious;

  /// Shown when a dashboard selection cannot be saved
  ///
  /// In en, this message translates to:
  /// **'Could not save the setting. Please try again later'**
  String get dashboardSettingSaveFailed;

  /// Label for dashboardAccountInUse
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get dashboardAccountInUse;

  /// Label for dashboardAccountClearSelection
  ///
  /// In en, this message translates to:
  /// **'Clear default account'**
  String get dashboardAccountClearSelection;

  /// Label for dashboardAccountClearHint
  ///
  /// In en, this message translates to:
  /// **'This only clears the home selection. No accounts or records are deleted.'**
  String get dashboardAccountClearHint;

  /// Label for dashboardAccountOneEntry
  ///
  /// In en, this message translates to:
  /// **'For this entry only'**
  String get dashboardAccountOneEntry;

  /// Label for Home
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// Hint for discovering events or places when there is no schedule today
  ///
  /// In en, this message translates to:
  /// **'Nothing planned today. Start with an event or place that interests you.'**
  String get homeInsightDiscover;

  /// Hint for when the day is ready for review
  ///
  /// In en, this message translates to:
  /// **'Today\'s schedule is connected to memories, money, and points for one-step review.'**
  String get homeInsightReadyForReview;

  /// Home insight for conflicting schedules
  ///
  /// In en, this message translates to:
  /// **'{count} schedules overlap today or tomorrow. Consider adjusting your plan first.'**
  String homeInsightResolveConflicts(int count);

  /// Home insight for ended unfinished schedules
  ///
  /// In en, this message translates to:
  /// **'{count} ended schedules still need review today. Do not let important tasks slip away.'**
  String homeInsightReviewOverdue(int count);

  /// Compact hint for the integrated journey completion workflow
  ///
  /// In en, this message translates to:
  /// **'When completing a schedule, you can also update the items below.'**
  String get homeJourneyReviewHint;

  /// Label for language
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Label for language Chinese
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get languageChinese;

  /// Label for language English
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Label for language Japanese
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get languageJapanese;

  /// Label for language Korean
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get languageKorean;

  /// ==========================================================================
  ///
  /// In en, this message translates to:
  /// **'pageRelated'**
  String get pageRelated;

  /// Label for pageSelectorTooltip
  ///
  /// In en, this message translates to:
  /// **'Function menu'**
  String get pageSelectorTooltip;

  /// Label for Settings
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Label for userMenuButton
  ///
  /// In en, this message translates to:
  /// **'User Menu'**
  String get userMenuButton;

  /// Account deletion request is only available in cloud mode
  ///
  /// In en, this message translates to:
  /// **'Account deletion requests are available in cloud mode only. Switch the storage location to cloud before submitting a request.'**
  String get accountDeletionCloudOnly;

  /// Label for adminPricingAccountingQuota
  ///
  /// In en, this message translates to:
  /// **'Accounting records'**
  String get adminPricingAccountingQuota;

  /// Label for adminPricingAnswerDays
  ///
  /// In en, this message translates to:
  /// **'Answer history days'**
  String get adminPricingAnswerDays;

  /// Label for adminPricingCalendarQuota
  ///
  /// In en, this message translates to:
  /// **'Calendar records'**
  String get adminPricingCalendarQuota;

  /// Label for adminPricingCreate
  ///
  /// In en, this message translates to:
  /// **'Create version'**
  String get adminPricingCreate;

  /// Label for adminPricingCreated
  ///
  /// In en, this message translates to:
  /// **'New pricing version created; existing benefits are unchanged'**
  String get adminPricingCreated;

  /// No description provided for @adminPricingCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save the pricing version: {error}'**
  String adminPricingCreateFailed(String error);

  /// No description provided for @adminPricingDeleteConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? This is only allowed when no subscription or entitlement uses it.'**
  String adminPricingDeleteConfirmation(String name);

  /// Label for adminPricingDeleted
  ///
  /// In en, this message translates to:
  /// **'Pricing version deleted.'**
  String get adminPricingDeleted;

  /// Label for adminPricingDeleteInUse
  ///
  /// In en, this message translates to:
  /// **'This version has been used and cannot be edited or deleted. Create a new version.'**
  String get adminPricingDeleteInUse;

  /// Pricing type and price validation hint
  ///
  /// In en, this message translates to:
  /// **'Free plans cost 0; paid plans must cost more than 0.'**
  String get adminPricingPriceRule;

  /// Label for adminPricingDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Delete pricing version'**
  String get adminPricingDeleteTitle;

  /// Label for adminPricingEffectiveDate
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get adminPricingEffectiveDate;

  /// Label for adminPricingGameQuota
  ///
  /// In en, this message translates to:
  /// **'Custom questions'**
  String get adminPricingGameQuota;

  /// Label for adminPricingImageQuota
  ///
  /// In en, this message translates to:
  /// **'Images (MB)'**
  String get adminPricingImageQuota;

  /// Label for adminPricingLocalZeroUnlimited
  ///
  /// In en, this message translates to:
  /// **'0 means unlimited device core records and questions. Cloud submission limits are set separately.'**
  String get adminPricingLocalZeroUnlimited;

  /// Label for adminPricingMemoryQuota
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get adminPricingMemoryQuota;

  /// Label for adminPricingPointQuota
  ///
  /// In en, this message translates to:
  /// **'Point records'**
  String get adminPricingPointQuota;

  /// Label for adminPricingQuarterlyPrice
  ///
  /// In en, this message translates to:
  /// **'Quarterly price (TWD)'**
  String get adminPricingQuarterlyPrice;

  /// Label for adminPricingRequired
  ///
  /// In en, this message translates to:
  /// **'Enter a version name and all numbers'**
  String get adminPricingRequired;

  /// Label for adminPricingShareQuota
  ///
  /// In en, this message translates to:
  /// **'Calendar shares'**
  String get adminPricingShareQuota;

  /// Label for adminPricingSubtitle
  ///
  /// In en, this message translates to:
  /// **'Applies to future payments and add-ons only'**
  String get adminPricingSubtitle;

  /// Label for adminPricingTitle
  ///
  /// In en, this message translates to:
  /// **'Create user pricing version'**
  String get adminPricingTitle;

  /// Label for admin pricing update
  ///
  /// In en, this message translates to:
  /// **'Update version'**
  String get adminPricingUpdate;

  /// Label for adminPricingUpdated
  ///
  /// In en, this message translates to:
  /// **'User pricing version updated; existing subscription snapshots are unchanged'**
  String get adminPricingUpdated;

  /// Label for adminPricingVersionHint
  ///
  /// In en, this message translates to:
  /// **'Example: 2026-Q4'**
  String get adminPricingVersionHint;

  /// Label for adminPricingVersionName
  ///
  /// In en, this message translates to:
  /// **'Version name'**
  String get adminPricingVersionName;

  /// Label for adminSubscriptionAddQuota
  ///
  /// In en, this message translates to:
  /// **'Add quota without replacing current benefits'**
  String get adminSubscriptionAddQuota;

  /// Label for adminSubscriptionAddQuotaHint
  ///
  /// In en, this message translates to:
  /// **'The new quota is added to unexpired quota'**
  String get adminSubscriptionAddQuotaHint;

  /// Label for adminSubscriptionCloud
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get adminSubscriptionCloud;

  /// Delete all user subscription settings
  ///
  /// In en, this message translates to:
  /// **'Delete all subscription and quota settings'**
  String get adminSubscriptionDeleteAll;

  /// Delete subscription confirmation
  ///
  /// In en, this message translates to:
  /// **'Delete the subscription and quota settings for {email}? The user\'s data will not be deleted.'**
  String adminSubscriptionDeleteConfirmation(String email);

  /// Subscription deletion success
  ///
  /// In en, this message translates to:
  /// **'Subscription and quota settings deleted.'**
  String get adminSubscriptionDeleted;

  /// Confirm deleting one allowance
  ///
  /// In en, this message translates to:
  /// **'Delete only the {version} allowance? Other allowances and user data will be kept.'**
  String adminSubscriptionDeleteEntitlementConfirmation(String version);

  /// Delete subscription confirmation title
  ///
  /// In en, this message translates to:
  /// **'Delete subscription settings'**
  String get adminSubscriptionDeleteTitle;

  /// Label for adminSubscriptionEmail
  ///
  /// In en, this message translates to:
  /// **'User email'**
  String get adminSubscriptionEmail;

  /// Label for adminSubscriptionEmailOrAllHint
  ///
  /// In en, this message translates to:
  /// **'Enter an email for one user, or search while blank to list everyone.'**
  String get adminSubscriptionEmailOrAllHint;

  /// Label for adminSubscriptionAllUsers
  ///
  /// In en, this message translates to:
  /// **'All users: subscriptions and combined quotas'**
  String get adminSubscriptionAllUsers;

  /// Number of active user allowances
  ///
  /// In en, this message translates to:
  /// **'{count} active allowances'**
  String adminSubscriptionActiveCount(int count);

  /// One allowance deleted
  ///
  /// In en, this message translates to:
  /// **'This allowance was deleted. Other allowances were kept.'**
  String get adminSubscriptionEntitlementDeleted;

  /// Heading for individual user allowances
  ///
  /// In en, this message translates to:
  /// **'Created allowances'**
  String get adminSubscriptionEntitlements;

  /// Label for adminSubscriptionExpiry
  ///
  /// In en, this message translates to:
  /// **'Benefit expiry'**
  String get adminSubscriptionExpiry;

  /// Admin subscription expiry must be in the future
  ///
  /// In en, this message translates to:
  /// **'The expiry must be later than now. For same-day expiry, choose tomorrow or later.'**
  String get adminSubscriptionExpiryMustBeFuture;

  /// Label for adminSubscriptionSimilarQuotaTitle
  ///
  /// In en, this message translates to:
  /// **'Active allowance already exists'**
  String get adminSubscriptionSimilarQuotaTitle;

  /// Label for adminSubscriptionSimilarQuotaMessage
  ///
  /// In en, this message translates to:
  /// **'This user already has an active allowance. Add another entitlement anyway?'**
  String get adminSubscriptionSimilarQuotaMessage;

  /// Label for adminSubscriptionAddQuotaConfirm
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get adminSubscriptionAddQuotaConfirm;

  /// Admin subscription extension action
  ///
  /// In en, this message translates to:
  /// **'Extend'**
  String get adminSubscriptionExtend;

  /// Admin subscription extension action
  ///
  /// In en, this message translates to:
  /// **'Extend 90 days'**
  String get adminSubscriptionExtend90Days;

  /// Admin subscription extension success
  ///
  /// In en, this message translates to:
  /// **'Subscription extended by 90 days.'**
  String get adminSubscriptionExtended;

  /// Admin subscription extension success
  ///
  /// In en, this message translates to:
  /// **'Subscription extended by {days} days.'**
  String adminSubscriptionExtendedDays(int days);

  /// Number of days for an admin subscription extension
  ///
  /// In en, this message translates to:
  /// **'Extension days'**
  String get adminSubscriptionExtensionDays;

  /// Label for adminSubscriptionFree
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get adminSubscriptionFree;

  /// Label for adminSubscriptionInactiveWarning
  ///
  /// In en, this message translates to:
  /// **'The account and cloud data are removed after 3 months without changes.'**
  String get adminSubscriptionInactiveWarning;

  /// Invalid admin subscription extension days
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to 3650.'**
  String get adminSubscriptionInvalidExtensionDays;

  /// Subscription loaded for editing
  ///
  /// In en, this message translates to:
  /// **'The current subscription is ready to edit and save.'**
  String get adminSubscriptionLoadedForEditing;

  /// Label for adminSubscriptionLocal
  ///
  /// In en, this message translates to:
  /// **'Local unlimited'**
  String get adminSubscriptionLocal;

  /// Require a lookup before managing a subscription
  ///
  /// In en, this message translates to:
  /// **'Search for the user first.'**
  String get adminSubscriptionLookupRequired;

  /// Label for adminSubscriptionMultiplier
  ///
  /// In en, this message translates to:
  /// **'Quota multiplier'**
  String get adminSubscriptionMultiplier;

  /// Label for adminSubscriptionNoExpiry
  ///
  /// In en, this message translates to:
  /// **'The free plan has no expiry date'**
  String get adminSubscriptionNoExpiry;

  /// Message for adminSubscriptionNoPricing
  ///
  /// In en, this message translates to:
  /// **'Create a pricing version first'**
  String get adminSubscriptionNoPricing;

  /// Label for adminSubscriptionNote
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get adminSubscriptionNote;

  /// No user subscription was found
  ///
  /// In en, this message translates to:
  /// **'No subscription found'**
  String get adminSubscriptionNotFound;

  /// Prompt to create after an empty lookup
  ///
  /// In en, this message translates to:
  /// **'You can create a new subscription for this user.'**
  String get adminSubscriptionNotFoundCreate;

  /// Label for adminSubscriptionPaid
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get adminSubscriptionPaid;

  /// Label for adminSubscriptionPlan
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get adminSubscriptionPlan;

  /// Label for adminSubscriptionPricingVersion
  ///
  /// In en, this message translates to:
  /// **'Pricing version'**
  String get adminSubscriptionPricingVersion;

  /// Label for adminSubscriptionSave
  ///
  /// In en, this message translates to:
  /// **'Save subscription'**
  String get adminSubscriptionSave;

  /// Label for adminSubscriptionSaved
  ///
  /// In en, this message translates to:
  /// **'Subscription saved'**
  String get adminSubscriptionSaved;

  /// No description provided for @adminSubscriptionSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String adminSubscriptionSaveFailed(String error);

  /// Label for adminSubscriptionStoragePlan
  ///
  /// In en, this message translates to:
  /// **'Storage plan'**
  String get adminSubscriptionStoragePlan;

  /// Label for adminSubscriptionSubtitle
  ///
  /// In en, this message translates to:
  /// **'Apply the pricing and quota purchased'**
  String get adminSubscriptionSubtitle;

  /// No description provided for @adminSubscriptionTimes.
  ///
  /// In en, this message translates to:
  /// **'{count}×'**
  String adminSubscriptionTimes(int count);

  /// Label for adminSubscriptionTitle
  ///
  /// In en, this message translates to:
  /// **'Manage subscription'**
  String get adminSubscriptionTitle;

  /// User was not found while managing a subscription
  ///
  /// In en, this message translates to:
  /// **'User account not found'**
  String get adminSubscriptionUserNotFound;

  /// Label for admin vendor pricing created
  ///
  /// In en, this message translates to:
  /// **'Organizer pricing version created.'**
  String get adminVendorPricingCreated;

  /// Label for admin vendor pricing subtitle
  ///
  /// In en, this message translates to:
  /// **'Future purchases use the latest effective version; existing entitlements keep their snapshot.'**
  String get adminVendorPricingSubtitle;

  /// Label for admin vendor pricing title
  ///
  /// In en, this message translates to:
  /// **'Create vendor pricing version'**
  String get adminVendorPricingTitle;

  /// Label for admin vendor pricing updated
  ///
  /// In en, this message translates to:
  /// **'Organizer pricing version updated.'**
  String get adminVendorPricingUpdated;

  /// Label for admin vendor subscription saved
  ///
  /// In en, this message translates to:
  /// **'Organizer subscription saved.'**
  String get adminVendorSubscriptionSaved;

  /// Label for admin vendor subscription subtitle
  ///
  /// In en, this message translates to:
  /// **'Assign a pricing version, allowance multiplier and expiry date to an organizer account.'**
  String get adminVendorSubscriptionSubtitle;

  /// Label for admin vendor subscription title
  ///
  /// In en, this message translates to:
  /// **'Manage organizer subscription'**
  String get adminVendorSubscriptionTitle;

  /// Calendar sharing quota error
  ///
  /// In en, this message translates to:
  /// **'You have reached the calendar sharing limit. Please remove an existing share or upgrade your plan.'**
  String get calendarInvitationQuotaExceeded;

  /// Label for dataCleanupCloudExplanation
  ///
  /// In en, this message translates to:
  /// **'Review current cloud overages, then remove only the excess or all personal cloud data.'**
  String get dataCleanupCloudExplanation;

  /// Label for dataStorageCloud
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get dataStorageCloud;

  /// Label for dataStorageCloudWarning
  ///
  /// In en, this message translates to:
  /// **'Cloud data is available across devices and is subject to your plan limits.'**
  String get dataStorageCloudWarning;

  /// Label for dataStorageLocal
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get dataStorageLocal;

  /// Device storage is not enabled for this account
  ///
  /// In en, this message translates to:
  /// **'Device storage access has not been enabled for this account.'**
  String get localAccessRequired;

  /// Calendar holiday data could not be fully obtained
  ///
  /// In en, this message translates to:
  /// **'Some holiday information is unavailable.'**
  String get calendarHolidaysUnavailable;

  /// First read of the month’s calendar events
  ///
  /// In en, this message translates to:
  /// **'Loading this month’s events…'**
  String get calendarLoadingEvents;

  /// Loading a selected calendar day
  ///
  /// In en, this message translates to:
  /// **'Loading events for {date}…'**
  String calendarDayReading(String date);

  /// Could not load a selected calendar day
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load events for {date}.'**
  String calendarDayReadFailed(String date);

  /// Refreshing a month without hiding cached calendar events
  ///
  /// In en, this message translates to:
  /// **'Refreshing this month’s events…'**
  String get calendarRefreshingEvents;

  /// Calendar refresh failed and previous events remain visible
  ///
  /// In en, this message translates to:
  /// **'Couldn’t refresh. Showing the last loaded events.'**
  String get calendarShowingPreviousEvents;

  /// Label for dataStorageLocalWarning
  ///
  /// In en, this message translates to:
  /// **'Local data is visible only on this device, browser, and browser profile. It will not automatically appear on another device, browser, or profile. Removing the app or clearing site or browser data may permanently delete it. It can be moved to the cloud when it fits your plan limits.'**
  String get dataStorageLocalWarning;

  /// Label for storageSettingsCurrentLocation
  ///
  /// In en, this message translates to:
  /// **'Current storage'**
  String get storageSettingsCurrentLocation;

  /// Label for storageSettingsTransfer
  ///
  /// In en, this message translates to:
  /// **'Move data'**
  String get storageSettingsTransfer;

  /// Label for storageSettingsReconnectToTransfer
  ///
  /// In en, this message translates to:
  /// **'Signing in again while online lets you move your data between this device and the cloud.'**
  String get storageSettingsReconnectToTransfer;

  /// Label for storageSettingsTransferDescription
  ///
  /// In en, this message translates to:
  /// **'Moving data changes where it is stored. You’ll be asked to confirm first.'**
  String get storageSettingsTransferDescription;

  /// Label for storageSettingsExportDescription
  ///
  /// In en, this message translates to:
  /// **'Export a copy without moving or deleting the original data.'**
  String get storageSettingsExportDescription;

  /// Data storage settings Excel export confirmation or result
  ///
  /// In en, this message translates to:
  /// **'Included data'**
  String get storageExportScope;

  /// Data storage settings Excel export confirmation or result
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get dataExportCalendar;

  /// Data storage settings Excel export confirmation or result
  ///
  /// In en, this message translates to:
  /// **'Accounting accounts and entries'**
  String get dataExportAccounting;

  /// Data storage settings Excel export confirmation or result
  ///
  /// In en, this message translates to:
  /// **'Points accounts and entries'**
  String get dataExportPoints;

  /// Data storage settings Excel export confirmation or result
  ///
  /// In en, this message translates to:
  /// **'No data to export in this scope.'**
  String get storageExportEmpty;

  /// Data storage settings Excel export confirmation or result
  ///
  /// In en, this message translates to:
  /// **'Exporting…'**
  String get storageExportWorking;

  /// Label for storageSettingsDeviceExportOnly
  ///
  /// In en, this message translates to:
  /// **'This screen exports data stored on this device only.'**
  String get storageSettingsDeviceExportOnly;

  /// Label for storageSettingsCleanupDescription
  ///
  /// In en, this message translates to:
  /// **'Cleanup removes data. Review the scope before confirming.'**
  String get storageSettingsCleanupDescription;

  /// Label for dataStorageTitle
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get dataStorageTitle;

  /// No description provided for @dataUploadQuotaExceeded.
  ///
  /// In en, this message translates to:
  /// **'Upload cancelled: {resource} currently uses {used} cloud records; this upload adds {incoming}, but the plan limit is {quota}.'**
  String dataUploadQuotaExceeded(String resource, int used, int incoming, int quota);

  /// Label for dataUploadToCloud
  ///
  /// In en, this message translates to:
  /// **'Upload local data to cloud (Admin)'**
  String get dataUploadToCloud;

  /// Move local data to cloud action
  ///
  /// In en, this message translates to:
  /// **'Move local data to cloud'**
  String get dataUploadToCloudAction;

  /// Label for dataUploadToCloudConfirm
  ///
  /// In en, this message translates to:
  /// **'All local data will first be checked against your current plan limits. Local copies are deleted and cloud mode is enabled only after the entire upload is verified. If it exceeds a limit or fails, local mode remains active. Continue?'**
  String get dataUploadToCloudConfirm;

  /// Label for dataUploadToCloudFailed
  ///
  /// In en, this message translates to:
  /// **'The upload was cancelled. All local records remain on this device.'**
  String get dataUploadToCloudFailed;

  /// Label for dataUploadToCloudSuccess
  ///
  /// In en, this message translates to:
  /// **'Local data was uploaded to the cloud.'**
  String get dataUploadToCloudSuccess;

  /// Label for quotaFreePeriodActive
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get quotaFreePeriodActive;

  /// Label for quotaFreePeriodAutomaticHint
  ///
  /// In en, this message translates to:
  /// **'Limits are suspended only between the selected start and end times.'**
  String get quotaFreePeriodAutomaticHint;

  /// Label for quotaFreePeriodClear
  ///
  /// In en, this message translates to:
  /// **'Clear setting'**
  String get quotaFreePeriodClear;

  /// Label for quotaFreePeriodClearConfirm
  ///
  /// In en, this message translates to:
  /// **'Remove the configured no-limit period? Normal plan limits will apply immediately.'**
  String get quotaFreePeriodClearConfirm;

  /// Label for quotaFreePeriodCleared
  ///
  /// In en, this message translates to:
  /// **'No-limit promotion removed.'**
  String get quotaFreePeriodCleared;

  /// Label for quotaFreePeriodDescription
  ///
  /// In en, this message translates to:
  /// **'New cloud records do not count against plan limits during this period. Normal limits resume automatically afterward.'**
  String get quotaFreePeriodDescription;

  /// Label for quotaFreePeriodDisabled
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get quotaFreePeriodDisabled;

  /// Label for quotaFreePeriodEdit
  ///
  /// In en, this message translates to:
  /// **'Edit period'**
  String get quotaFreePeriodEdit;

  /// Label for quotaFreePeriodEmpty
  ///
  /// In en, this message translates to:
  /// **'No no-limit periods have been configured.'**
  String get quotaFreePeriodEmpty;

  /// Label for quotaFreePeriodEnabled
  ///
  /// In en, this message translates to:
  /// **'Enable this period'**
  String get quotaFreePeriodEnabled;

  /// Label for quotaFreePeriodEnd
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get quotaFreePeriodEnd;

  /// Label for quotaFreePeriodEnded
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get quotaFreePeriodEnded;

  /// Label for quotaFreePeriodInvalidRange
  ///
  /// In en, this message translates to:
  /// **'The end time must be later than the start time.'**
  String get quotaFreePeriodInvalidRange;

  /// Label for quotaFreePeriodName
  ///
  /// In en, this message translates to:
  /// **'Promotion name'**
  String get quotaFreePeriodName;

  /// Label for quotaFreePeriodNew
  ///
  /// In en, this message translates to:
  /// **'Create a period'**
  String get quotaFreePeriodNew;

  /// Label for quotaFreePeriodSaved
  ///
  /// In en, this message translates to:
  /// **'No-limit promotion saved.'**
  String get quotaFreePeriodSaved;

  /// Label for quotaFreePeriodSaveFailed
  ///
  /// In en, this message translates to:
  /// **'Could not save the no-limit promotion.'**
  String get quotaFreePeriodSaveFailed;

  /// Label for quotaFreePeriodScheduled
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get quotaFreePeriodScheduled;

  /// Label for quotaFreePeriodStart
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get quotaFreePeriodStart;

  /// Label for quotaFreePeriodTitle
  ///
  /// In en, this message translates to:
  /// **'No-limit promotion'**
  String get quotaFreePeriodTitle;

  /// Label for quotaFreePeriodTargetAccounts
  ///
  /// In en, this message translates to:
  /// **'Eligible accounts'**
  String get quotaFreePeriodTargetAccounts;

  /// Label for quotaFreePeriodTargetAccountsHint
  ///
  /// In en, this message translates to:
  /// **'Enter multiple emails separated by commas or new lines. Leave blank for all regular users.'**
  String get quotaFreePeriodTargetAccountsHint;

  /// Label for quotaFreePeriodAllUsers
  ///
  /// In en, this message translates to:
  /// **'Applies to all regular users'**
  String get quotaFreePeriodAllUsers;

  /// No description provided for @quotaFreePeriodSelectedUsers.
  ///
  /// In en, this message translates to:
  /// **'Only {count} selected accounts'**
  String quotaFreePeriodSelectedUsers(int count);

  /// User-facing no-limit promotion banner
  ///
  /// In en, this message translates to:
  /// **'New records are unlimited during this promotion, and you can switch freely between cloud and this device. Your regular plan limits return afterward.'**
  String get quotaFreePeriodUserBanner;

  /// Compact no-limit promotion banner
  ///
  /// In en, this message translates to:
  /// **'New records are unlimited during this promotion.'**
  String get quotaFreePeriodUserBannerShort;

  /// How to open promotion details
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get quotaFreePeriodDetailsHint;

  /// No description provided for @quotaFreePeriodEndsOn.
  ///
  /// In en, this message translates to:
  /// **'The promotion ends on {date}.'**
  String quotaFreePeriodEndsOn(String date);

  /// No-limit promotion ends today
  ///
  /// In en, this message translates to:
  /// **'This promotion ends today.'**
  String get quotaFreePeriodEndingToday;

  /// No description provided for @quotaFreePeriodEndingInDays.
  ///
  /// In en, this message translates to:
  /// **'This promotion ends in {days} days.'**
  String quotaFreePeriodEndingInDays(int days);

  /// Optional promotion ending reminder days
  ///
  /// In en, this message translates to:
  /// **'Remind before ending (days, optional)'**
  String get quotaFreePeriodReminderDays;

  /// Promotion reminder days hint
  ///
  /// In en, this message translates to:
  /// **'Leave blank to show only the standard promotion message through the final day.'**
  String get quotaFreePeriodReminderDaysHint;

  /// Invalid promotion reminder days
  ///
  /// In en, this message translates to:
  /// **'Enter 1–365 reminder days, or leave it blank.'**
  String get quotaFreePeriodReminderDaysInvalid;

  /// No description provided for @quotaFreePeriodReminderSummary.
  ///
  /// In en, this message translates to:
  /// **'Notify users {days} days before ending'**
  String quotaFreePeriodReminderSummary(int days);

  /// Label for quotaFreePeriodUnnamed
  ///
  /// In en, this message translates to:
  /// **'Unnamed promotion'**
  String get quotaFreePeriodUnnamed;

  /// Label for record category allowance
  ///
  /// In en, this message translates to:
  /// **'Allowance'**
  String get recordCategoryAllowance;

  /// Label for subscriptionActualQuotaTitle
  ///
  /// In en, this message translates to:
  /// **'Your current version and usage'**
  String get subscriptionActualQuotaTitle;

  /// Cloud plan with pricing version
  ///
  /// In en, this message translates to:
  /// **'Cloud {version}'**
  String subscriptionCloudVersionName(String version);

  /// Label for subscriptionCommonFeatures
  ///
  /// In en, this message translates to:
  /// **'Included with both plans'**
  String get subscriptionCommonFeatures;

  /// Label for subscriptionCommonFeaturesDetail
  ///
  /// In en, this message translates to:
  /// **'Calendar, accounting, points, recommended events and attractions, and the administrator question bank. Local-device data remains unlimited. Stocks and Business Plan are administrator-only.'**
  String get subscriptionCommonFeaturesDetail;

  /// Current unlimited administrator access
  ///
  /// In en, this message translates to:
  /// **'Current access: Administrator (unlimited)'**
  String get subscriptionCurrentAdmin;

  /// Current cloud Plus plan
  ///
  /// In en, this message translates to:
  /// **'Current: Cloud Plus'**
  String get subscriptionCurrentCloudPlus;

  /// Label for subscriptionCurrentFree
  ///
  /// In en, this message translates to:
  /// **'Current plan: Cloud Free'**
  String get subscriptionCurrentFree;

  /// Current local Plus plan
  ///
  /// In en, this message translates to:
  /// **'Current: Local Plus'**
  String get subscriptionCurrentLocalPlus;

  /// Label for subscriptionDeleteRecordHint
  ///
  /// In en, this message translates to:
  /// **'Deleting this record will also recalculate today and total values.'**
  String get subscriptionDeleteRecordHint;

  /// No description provided for @subscriptionDowngradeWarning.
  ///
  /// In en, this message translates to:
  /// **'Your cloud data exceeds the free allowance. Remove or move the excess by {date}.'**
  String subscriptionDowngradeWarning(String date);

  /// No description provided for @subscriptionExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Subscription expires within {days} days'**
  String subscriptionExpiringSoon(int days);

  /// No description provided for @subscriptionPartialExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Some subscriptions expire within {days} days'**
  String subscriptionPartialExpiringSoon(int days);

  /// Remaining quota notice after a partial subscription expiry
  ///
  /// In en, this message translates to:
  /// **'Other subscriptions remain active. Your cumulative quota after expiry is shown below.'**
  String get subscriptionPartialExpiryImpact;

  /// Label for subscriptionExpiringCloudImpact
  ///
  /// In en, this message translates to:
  /// **'After expiry, your remaining active cloud quota applies, or the free quota if no paid quota remains. Excess data is subject to cleanup after the grace period.'**
  String get subscriptionExpiringCloudImpact;

  /// Label for subscriptionExpiringLocalImpact
  ///
  /// In en, this message translates to:
  /// **'Without renewal, an applicable free device plan still lets you add or edit data. Otherwise, you can only view or delete device data.'**
  String get subscriptionExpiringLocalImpact;

  /// Calendar sharing is available only when using cloud storage
  ///
  /// In en, this message translates to:
  /// **'Calendar sharing is only available in cloud storage mode.'**
  String get subscriptionLocalNoCalendarSharing;

  /// Label for subscriptionQuotaScheduleTitle
  ///
  /// In en, this message translates to:
  /// **'Quota changes at expiry'**
  String get subscriptionQuotaScheduleTitle;

  /// No description provided for @subscriptionQuotaAfterExpiry.
  ///
  /// In en, this message translates to:
  /// **'Available quota after {date}'**
  String subscriptionQuotaAfterExpiry(String date);

  /// Label for subscriptionEffectiveDate
  ///
  /// In en, this message translates to:
  /// **'Effective date'**
  String get subscriptionEffectiveDate;

  /// Label for subscriptionFreeName
  ///
  /// In en, this message translates to:
  /// **'Cloud Free'**
  String get subscriptionFreeName;

  /// Label for subscriptionFreePrice
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get subscriptionFreePrice;

  /// Label for subscriptionImagePlusOnly
  ///
  /// In en, this message translates to:
  /// **'Photo uploads are available with Plus.'**
  String get subscriptionImagePlusOnly;

  /// Label for subscriptionImageStorage
  ///
  /// In en, this message translates to:
  /// **'Photo storage'**
  String get subscriptionImageStorage;

  /// Label for subscriptionInactiveAccountWarning
  ///
  /// In en, this message translates to:
  /// **'Free accounts have no expiry date. If no data is added or changed for 3 months, the account and its cloud data will be automatically removed.'**
  String get subscriptionInactiveAccountWarning;

  /// Latest local pricing version
  ///
  /// In en, this message translates to:
  /// **'Local Plus version for the next payment'**
  String get subscriptionLatestLocalVersionTitle;

  /// Local answer history retention
  ///
  /// In en, this message translates to:
  /// **'No limit on answer history stored on this device'**
  String get subscriptionLocalAnswerHistory;

  /// Label for subscriptionLocalPaidFeature
  ///
  /// In en, this message translates to:
  /// **'While subscribed, records and photos on this device have no limit; data does not automatically appear on other devices'**
  String get subscriptionLocalPaidFeature;

  /// Label for subscriptionCloudSubmissionUsage
  ///
  /// In en, this message translates to:
  /// **'Cloud submission usage'**
  String get subscriptionCloudSubmissionUsage;

  /// Label for subscriptionLocalPaidName
  ///
  /// In en, this message translates to:
  /// **'Device Plus'**
  String get subscriptionLocalPaidName;

  /// No description provided for @subscriptionLocalUsage.
  ///
  /// In en, this message translates to:
  /// **'Stored on this device: {used} / No limit'**
  String subscriptionLocalUsage(int used);

  /// Local plan with pricing version
  ///
  /// In en, this message translates to:
  /// **'Device {version}'**
  String subscriptionLocalVersionName(String version);

  /// Cloud pricing version for next payment
  ///
  /// In en, this message translates to:
  /// **'Next payment: Cloud {version}'**
  String subscriptionNextCloudVersionName(String version);

  /// Latest cloud pricing version
  ///
  /// In en, this message translates to:
  /// **'Cloud version for the next payment'**
  String get subscriptionNextCloudVersionTitle;

  /// Local pricing version for next payment
  ///
  /// In en, this message translates to:
  /// **'Next payment: Device {version}'**
  String subscriptionNextLocalVersionName(String version);

  /// Label for subscriptionNextVersionTitle
  ///
  /// In en, this message translates to:
  /// **'Latest version for your next payment'**
  String get subscriptionNextVersionTitle;

  /// No description provided for @subscriptionOverageItem.
  ///
  /// In en, this message translates to:
  /// **'{resource}: {used}/{quota} (over by {excess})'**
  String subscriptionOverageItem(String resource, int used, int quota, int excess);

  /// Label for subscriptionPlansTitle
  ///
  /// In en, this message translates to:
  /// **'Plans and subscription'**
  String get subscriptionPlansTitle;

  /// Label for subscriptionPlusName
  ///
  /// In en, this message translates to:
  /// **'Cloud Plus'**
  String get subscriptionPlusName;

  /// Label for subscriptionPlusPersonalRecords
  ///
  /// In en, this message translates to:
  /// **'300 cloud records each for calendar, accounting, points, and memories'**
  String get subscriptionPlusPersonalRecords;

  /// Label for subscriptionPlusPrice
  ///
  /// In en, this message translates to:
  /// **'From NT\$129 / quarter'**
  String get subscriptionPlusPrice;

  /// Label for subscriptionPricingVersion
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get subscriptionPricingVersion;

  /// Label for subscriptionPurchaseComingSoon
  ///
  /// In en, this message translates to:
  /// **'In-app subscription coming soon'**
  String get subscriptionPurchaseComingSoon;

  /// Label for subscriptionPurchaseExplanation
  ///
  /// In en, this message translates to:
  /// **'Plus cannot be purchased yet. Once store billing is available, this page will show the official price, renewal terms, purchase, restore, and subscription management actions.'**
  String get subscriptionPurchaseExplanation;

  /// Label for subscriptionQuarterlyPayment
  ///
  /// In en, this message translates to:
  /// **'Quarterly payment'**
  String get subscriptionQuarterlyPayment;

  /// Label for subscriptionQuotaMultiplier
  ///
  /// In en, this message translates to:
  /// **'Quota multiplier'**
  String get subscriptionQuotaMultiplier;

  /// Label for subscriptionQuotaReached
  ///
  /// In en, this message translates to:
  /// **'This plan has reached its limit. Delete older data before adding more, or upgrade to Plus.'**
  String get subscriptionQuotaReached;

  /// No description provided for @subscriptionQuotaReachedDetail.
  ///
  /// In en, this message translates to:
  /// **'Cloud limit reached: {used} of {quota} records are in use, so {remaining} more can be added. Delete an older record, switch to this device, or upgrade to Plus.'**
  String subscriptionQuotaReachedDetail(int used, int quota, int remaining);

  /// Label for subscriptionRenewalRequired
  ///
  /// In en, this message translates to:
  /// **'Changes were rejected. Refresh your quota; if the issue persists, contact an administrator.'**
  String get subscriptionRenewalRequired;

  /// No description provided for @subscriptionUsage.
  ///
  /// In en, this message translates to:
  /// **'Used {used} / {quota}'**
  String subscriptionUsage(int used, int quota);

  /// No description provided for @subscriptionValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String subscriptionValidUntil(String date);

  /// No description provided for @subscriptionVersionOffer.
  ///
  /// In en, this message translates to:
  /// **'{version} · Effective {date} · NT\${price} per quarter'**
  String subscriptionVersionOffer(String version, String date, int price);

  /// Label for vendor content quota reached
  ///
  /// In en, this message translates to:
  /// **'The active-listing allowance is full. Remove an active listing or upgrade the organizer plan.'**
  String get vendorContentQuotaReached;

  /// Label for vendor image quota reached
  ///
  /// In en, this message translates to:
  /// **'The organizer image allowance is full. Remove images or upgrade the organizer plan.'**
  String get vendorImageQuotaReached;

  /// No description provided for @vendorPlanActivityQuota.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} unexpired event submissions'**
  String vendorPlanActivityQuota(int count);

  /// No description provided for @vendorPlanAttractionQuota.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} unexpired place submissions'**
  String vendorPlanAttractionQuota(int count);

  /// No description provided for @vendorPlanImageQuota.
  ///
  /// In en, this message translates to:
  /// **'{count} MB image storage'**
  String vendorPlanImageQuota(int count);

  /// Label for vendor pricing active only note
  ///
  /// In en, this message translates to:
  /// **'Listing allowances count content that has not ended. Expired content does not occupy an active-listing allowance.'**
  String get vendorPricingActiveOnlyNote;

  /// Label for vendor pricing description
  ///
  /// In en, this message translates to:
  /// **'Start free, then expand the number of public listings and the reporting period as your organization grows.'**
  String get vendorPricingDescription;

  /// Label for vendor pricing title
  ///
  /// In en, this message translates to:
  /// **'Organizer plans'**
  String get vendorPricingTitle;

  /// Label for vendor quota full hint
  ///
  /// In en, this message translates to:
  /// **'An allowance is full. Upgrade or remove an active listing before adding more.'**
  String get vendorQuotaFullHint;

  /// Label for vendor quota near full hint
  ///
  /// In en, this message translates to:
  /// **'An allowance is almost full. Review the available plans before your next submission.'**
  String get vendorQuotaNearFullHint;

  /// No description provided for @vendorQuotaRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count}{suffix} remaining'**
  String vendorQuotaRemaining(int count, String suffix);

  /// Label for weatherClouds
  ///
  /// In en, this message translates to:
  /// **'Cloudy'**
  String get weatherClouds;

  /// Label for addToSchedule
  ///
  /// In en, this message translates to:
  /// **'Add to schedule'**
  String get addToSchedule;

  /// Tooltip for adding a recommendation to the calendar
  ///
  /// In en, this message translates to:
  /// **'Add to calendar'**
  String get addToCalendarHint;

  /// Tooltip for adding a calendar event to memories
  ///
  /// In en, this message translates to:
  /// **'Add to memories'**
  String get addToMemoryHint;

  /// Action for copying an event-like record to another page
  ///
  /// In en, this message translates to:
  /// **'Copy content'**
  String get copyContent;

  /// Explanation shown before choosing a copy destination
  ///
  /// In en, this message translates to:
  /// **'This creates an independent record and leaves the original unchanged.'**
  String get copyContentHint;

  /// Title for selecting a copy destination
  ///
  /// In en, this message translates to:
  /// **'Copy to'**
  String get copyToPage;

  /// Action description for copying to the calendar
  ///
  /// In en, this message translates to:
  /// **'Add a new event to your calendar.'**
  String get copyCalendarDestinationHint;

  /// Action description for copying to memories
  ///
  /// In en, this message translates to:
  /// **'Save a new memory.'**
  String get copyMemoryDestinationHint;

  /// Shown when a saved copy could not be followed by a refresh
  ///
  /// In en, this message translates to:
  /// **'The view could not be refreshed.'**
  String get copyRefreshPending;

  /// Label for addSchedule
  ///
  /// In en, this message translates to:
  /// **'Add schedule'**
  String get addSchedule;

  /// Label for calendarCancelAllShares
  ///
  /// In en, this message translates to:
  /// **'Stop sharing all events'**
  String get calendarCancelAllShares;

  /// Label for calendarCancelSingleShare
  ///
  /// In en, this message translates to:
  /// **'Stop sharing this event'**
  String get calendarCancelSingleShare;

  /// Label for calendarInvitationAccept
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get calendarInvitationAccept;

  /// Label for calendarInvitationAccepted
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get calendarInvitationAccepted;

  /// Calendar invitation account error
  ///
  /// In en, this message translates to:
  /// **'That account could not be found.'**
  String get calendarInvitationAccountNotFound;

  /// Label for calendarInvitationDecline
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get calendarInvitationDecline;

  /// Label for calendarInvitationDeclined
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get calendarInvitationDeclined;

  /// Duplicate calendar invitation error
  ///
  /// In en, this message translates to:
  /// **'These events are already shared with this account.'**
  String get calendarInvitationDuplicate;

  /// Selected sharing event is unavailable
  ///
  /// In en, this message translates to:
  /// **'The selected event no longer exists or cannot be shared. Refresh and select it again.'**
  String get calendarInvitationEventUnavailable;

  /// Label for calendarInvitationFailed
  ///
  /// In en, this message translates to:
  /// **'Calendar invitation could not be updated.'**
  String get calendarInvitationFailed;

  /// Calendar invitation error with reason
  ///
  /// In en, this message translates to:
  /// **'Calendar invitation could not be updated: {reason}'**
  String calendarInvitationFailedWithReason(String reason);

  /// Label for calendarInvitationPending
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get calendarInvitationPending;

  /// Label for calendarInvitationRevoked
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get calendarInvitationRevoked;

  /// Cannot invite yourself to a calendar
  ///
  /// In en, this message translates to:
  /// **'You cannot invite your own account.'**
  String get calendarInvitationSelfInvite;

  /// Label for calendarInvitationSent
  ///
  /// In en, this message translates to:
  /// **'Invitation sent.'**
  String get calendarInvitationSent;

  /// Invitation state changed
  ///
  /// In en, this message translates to:
  /// **'The invitation status changed. Refresh and try again.'**
  String get calendarInvitationStateChanged;

  /// Label for calendarWholeShare
  ///
  /// In en, this message translates to:
  /// **'Entire calendar (edit and delete)'**
  String get calendarWholeShare;

  /// Description for calendarWholeShareDescription
  ///
  /// In en, this message translates to:
  /// **'After accepting, the invitee can view, edit, and delete your existing and future events. Deletions affect the original events. You can revoke access.'**
  String get calendarWholeShareDescription;

  /// Label for calendarSelectedReadOnly
  ///
  /// In en, this message translates to:
  /// **'Share selected events with view-only access.'**
  String get calendarSelectedReadOnly;

  /// Label for calendarInvite
  ///
  /// In en, this message translates to:
  /// **'Invite viewers'**
  String get calendarInvite;

  /// Fixed footer action to send the selected calendar events
  ///
  /// In en, this message translates to:
  /// **'Send share'**
  String get calendarSendShare;

  /// Label for calendarInviteHint
  ///
  /// In en, this message translates to:
  /// **'Enter account emails, separated by commas or new lines'**
  String get calendarInviteHint;

  /// Label for calendarDayEmpty
  ///
  /// In en, this message translates to:
  /// **'No events on this day.'**
  String get calendarDayEmpty;

  /// Label for calendarNoShareableEvents
  ///
  /// In en, this message translates to:
  /// **'There are no events available to share.'**
  String get calendarNoShareableEvents;

  /// Label for calendarNoSharedEvents
  ///
  /// In en, this message translates to:
  /// **'No events are currently shared.'**
  String get calendarNoSharedEvents;

  /// Label for calendarReceivedInvitations
  ///
  /// In en, this message translates to:
  /// **'Received invitations'**
  String get calendarReceivedInvitations;

  /// Search label for calendar invitation accounts
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get calendarSearchEmail;

  /// Search label for calendar shareable events
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get calendarSearchEvent;

  /// Validation shown when no calendar event is selected for sharing
  ///
  /// In en, this message translates to:
  /// **'Select at least one event to share.'**
  String get calendarSelectEventRequired;

  /// Label for calendarSentInvitations
  ///
  /// In en, this message translates to:
  /// **'Sent invitations'**
  String get calendarSentInvitations;

  /// Label for calendarShareAllEvents
  ///
  /// In en, this message translates to:
  /// **'Share all events'**
  String get calendarShareAllEvents;

  /// No description provided for @calendarSharedBy.
  ///
  /// In en, this message translates to:
  /// **'Shared by {account}'**
  String calendarSharedBy(String account);

  /// Label for calendarSharedReadOnly
  ///
  /// In en, this message translates to:
  /// **'Shared calendar · Read only'**
  String get calendarSharedReadOnly;

  /// Label for calendarShareEvents
  ///
  /// In en, this message translates to:
  /// **'Choose events to share'**
  String get calendarShareEvents;

  /// Label for calendarSharing
  ///
  /// In en, this message translates to:
  /// **'Calendar sharing'**
  String get calendarSharing;

  /// Confirmation shown after calendar sharing changes
  ///
  /// In en, this message translates to:
  /// **'Calendar sharing updated.'**
  String get calendarSharingUpdated;

  /// Label for calendarStopReceiving
  ///
  /// In en, this message translates to:
  /// **'Stop viewing'**
  String get calendarStopReceiving;

  /// ==========================================================================
  ///
  /// In en, this message translates to:
  /// **'pagCalendar'**
  String get pagCalendar;

  /// Label for reminderOptions
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderOptions;

  /// Label for reminderOptions15MinutesBefore
  ///
  /// In en, this message translates to:
  /// **'15 minutes before'**
  String get reminderOptions15MinutesBefore;

  /// Label for reminderOptions30MinutesBefore
  ///
  /// In en, this message translates to:
  /// **'30 minutes before'**
  String get reminderOptions30MinutesBefore;

  /// Label for reminderOptionsDefaultDayBefore8am
  ///
  /// In en, this message translates to:
  /// **'1 day before 8 am'**
  String get reminderOptionsDefaultDayBefore8am;

  /// Label for reminderOptionsDefaultSameDay8am
  ///
  /// In en, this message translates to:
  /// **'Sam day 8 am'**
  String get reminderOptionsDefaultSameDay8am;

  /// Label for reminderOptionsOneHourBefore
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get reminderOptionsOneHourBefore;

  /// Label for reminderOptionsOneMonthBefore
  ///
  /// In en, this message translates to:
  /// **'1 month before'**
  String get reminderOptionsOneMonthBefore;

  /// Label for reminderOptionsOneWeekBefore
  ///
  /// In en, this message translates to:
  /// **'1 week before'**
  String get reminderOptionsOneWeekBefore;

  /// Label for reminderOptionsTwoDaysBefore
  ///
  /// In en, this message translates to:
  /// **'2 days before'**
  String get reminderOptionsTwoDaysBefore;

  /// Label for reminderOptionsTwoWeeksBefore
  ///
  /// In en, this message translates to:
  /// **'2 weeks before'**
  String get reminderOptionsTwoWeeksBefore;

  /// Label for scheduleAlreadyStarted
  ///
  /// In en, this message translates to:
  /// **'Schedule already started'**
  String get scheduleAlreadyStarted;

  /// Label for an ended but unfinished next schedule
  ///
  /// In en, this message translates to:
  /// **'Schedule awaiting review'**
  String get scheduleAwaitingReview;

  /// Warning before saving an overlapping calendar event
  ///
  /// In en, this message translates to:
  /// **'This time overlaps with {count} unfinished schedule items:\n{details}\nSave anyway?'**
  String scheduleConflictBeforeSave(int count, String details);

  /// Title for the schedule conflict confirmation
  ///
  /// In en, this message translates to:
  /// **'Schedule conflict'**
  String get calendarConflictTitle;

  /// Label for the proposed event
  ///
  /// In en, this message translates to:
  /// **'This event'**
  String get calendarConflictDraft;

  /// Label for an existing overlapping event
  ///
  /// In en, this message translates to:
  /// **'Existing event'**
  String get calendarConflictExisting;

  /// Label for the overlapping interval
  ///
  /// In en, this message translates to:
  /// **'Overlap'**
  String get calendarConflictOverlap;

  /// Return to the draft without saving
  ///
  /// In en, this message translates to:
  /// **'Back to editing'**
  String get calendarConflictBackToEdit;

  /// Continue saving despite a conflict
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get calendarConflictSaveAnyway;

  /// Conflict lookup failure, distinct from a successful check
  ///
  /// In en, this message translates to:
  /// **'Could not check for conflicts. Nothing was saved.'**
  String get calendarConflictReadFailed;

  /// Label for scheduleConflictCount
  ///
  /// In en, this message translates to:
  /// **'{count} schedule time conflicts today and tomorrow'**
  String scheduleConflictCount(int count);

  /// Today schedule conflict count
  ///
  /// In en, this message translates to:
  /// **'Today has {count} schedule time conflicts'**
  String scheduleConflictToday(int count);

  /// Tomorrow schedule conflict count
  ///
  /// In en, this message translates to:
  /// **'Tomorrow has {count} schedule time conflicts'**
  String scheduleConflictTomorrow(int count);

  /// Confirmation shown before adding a duplicate calendar item
  ///
  /// In en, this message translates to:
  /// **'This item is already in your calendar. Add it again?'**
  String get scheduleDuplicateConfirmation;

  /// Reminder for an ended but unfinished schedule
  ///
  /// In en, this message translates to:
  /// **'This schedule has ended. Check whether it is complete.'**
  String get scheduleNeedsReview;

  /// Count of ended but unfinished schedules
  ///
  /// In en, this message translates to:
  /// **'{count} schedules need review'**
  String scheduleNeedsReviewCount(int count);

  /// Label for scheduleStartsInHours
  ///
  /// In en, this message translates to:
  /// **'Starts in {count} hr'**
  String scheduleStartsInHours(int count);

  /// Label for scheduleStartsInMinutes
  ///
  /// In en, this message translates to:
  /// **'Starts in {count} min'**
  String scheduleStartsInMinutes(int count);

  /// Label for todaySchedule
  ///
  /// In en, this message translates to:
  /// **'Today\'s schedule'**
  String get todaySchedule;

  /// Tomorrow schedule count shown on the home overview
  ///
  /// In en, this message translates to:
  /// **'Tomorrow: {count} schedules'**
  String tomorrowScheduleCount(int count);

  /// Label for upcomingSchedule
  ///
  /// In en, this message translates to:
  /// **'Upcoming Schedule'**
  String get upcomingSchedule;

  /// Open the calendar to view schedules hidden from the home preview
  ///
  /// In en, this message translates to:
  /// **'View {count} more schedules'**
  String viewRemainingSchedules(int count);

  /// Title for adding or editing an attraction
  ///
  /// In en, this message translates to:
  /// **'Add/Edit attraction'**
  String get attractionAddEdit;

  /// Label for completeEventMessage
  ///
  /// In en, this message translates to:
  /// **'Once completed, this trip will disappear from today\'s list.'**
  String get completeEventMessage;

  /// Label for completeEventTitle
  ///
  /// In en, this message translates to:
  /// **'Complete the schedule'**
  String get completeEventTitle;

  /// Label for eventCompletionOnly
  ///
  /// In en, this message translates to:
  /// **'Complete only the schedule'**
  String get eventCompletionOnly;

  /// Label for eventCompletionOptional
  ///
  /// In en, this message translates to:
  /// **'Optional records'**
  String get eventCompletionOptional;

  /// Label for eventCompletionReview
  ///
  /// In en, this message translates to:
  /// **'Records to add'**
  String get eventCompletionReview;

  /// Label for eventCompletionNoAccount
  ///
  /// In en, this message translates to:
  /// **'No account selected. You can still complete the schedule.'**
  String get eventCompletionNoAccount;

  /// Label for eventCompletionEnterAmount
  ///
  /// In en, this message translates to:
  /// **'Enter a value greater than zero'**
  String get eventCompletionEnterAmount;

  /// Label for eventCompletionRetryReminder
  ///
  /// In en, this message translates to:
  /// **'Retry reminder'**
  String get eventCompletionRetryReminder;

  /// Label for add event
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get eventAdd;

  /// Label for eventAddEdit
  ///
  /// In en, this message translates to:
  /// **'Add/Edit'**
  String get eventAddEdit;

  /// Label for add event ok
  ///
  /// In en, this message translates to:
  /// **'✅ Event added'**
  String get eventAddOk;

  /// Label for eventAddSub
  ///
  /// In en, this message translates to:
  /// **'Add detailed activities'**
  String get eventAddSub;

  /// Title of the sub-event timeline in the calendar editor
  ///
  /// In en, this message translates to:
  /// **'Sub-events'**
  String get calendarSubEvents;

  /// Add a sub-event to the current calendar draft
  ///
  /// In en, this message translates to:
  /// **'Add sub-event'**
  String get calendarAddSubEvent;

  /// Fallback for an unnamed sub-event draft
  ///
  /// In en, this message translates to:
  /// **'Untitled sub-event'**
  String get calendarUntitledSubEvent;

  /// Remove a sub-event from the calendar draft
  ///
  /// In en, this message translates to:
  /// **'Remove sub-event'**
  String get calendarRemoveSubEvent;

  /// Shown when saving a duplicate event
  ///
  /// In en, this message translates to:
  /// **'This event already exists'**
  String get eventAlreadyExists;

  /// Success message shown after completing a schedule
  ///
  /// In en, this message translates to:
  /// **'Schedule completed'**
  String get eventCompleted;

  /// Shown when a schedule completion could not be confirmed
  ///
  /// In en, this message translates to:
  /// **'Schedule completion could not be confirmed. Check the calendar before trying again.'**
  String get eventCompletionNotConfirmed;

  /// Shown when a schedule completion could not be confirmed due to account changes
  ///
  /// In en, this message translates to:
  /// **'A preferred account changed or is being updated. Check the selected accounts before adding any remaining records.'**
  String get eventCompletionAccountsChanged;

  /// Shown when a schedule completion was rolled back
  ///
  /// In en, this message translates to:
  /// **'The schedule and selected records were not saved.'**
  String get eventCompletionRolledBack;

  /// Optional schedule follow-ups whose writes were not confirmed
  ///
  /// In en, this message translates to:
  /// **'Not confirmed: {items}'**
  String eventCompletionUnconfirmed(String items);

  /// Label for eventCompletionCheckBeforeAdding
  ///
  /// In en, this message translates to:
  /// **'Check for a matching record before adding anything again.'**
  String get eventCompletionCheckBeforeAdding;

  /// An existing memory was not overwritten
  ///
  /// In en, this message translates to:
  /// **'A memory already exists and was left unchanged.'**
  String get eventCompletionMemoryKept;

  /// The schedule was already complete and no new records were created
  ///
  /// In en, this message translates to:
  /// **'This schedule was already completed. No related records were added.'**
  String get eventCompletionAlreadyDone;

  /// The schedule no longer exists or is unavailable
  ///
  /// In en, this message translates to:
  /// **'This schedule is no longer available. No related records were added.'**
  String get eventCompletionNotFound;

  /// The schedule was saved, but the device reminder could not be updated
  ///
  /// In en, this message translates to:
  /// **'Schedule saved, but this device’s reminder could not be updated.'**
  String get calendarCompletionReminderNotUpdated;

  /// Summary shown after completing a schedule and saving related records
  ///
  /// In en, this message translates to:
  /// **'Schedule completed: {items}'**
  String eventCompletedWithRecords(String items);

  /// Label for eventDelete
  ///
  /// In en, this message translates to:
  /// **'Delete event'**
  String get eventDelete;

  /// Expense direction for an event accounting record
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get eventExpense;

  /// Income direction for an event accounting record
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get eventIncome;

  /// Recommended event refresh button
  ///
  /// In en, this message translates to:
  /// **'Update recommended events'**
  String get eventRefresh;

  /// Recommended event refresh failure message
  ///
  /// In en, this message translates to:
  /// **'Could not update recommended events. Try again later.'**
  String get eventRefreshFailed;

  /// Recommended event refresh failure summary
  ///
  /// In en, this message translates to:
  /// **'Update not completed: {successful}/{attempted} sources succeeded; {failed} failed. Please try again later.'**
  String eventRefreshFailedSummary(int successful, int attempted, int failed);

  /// Recommended event refresh already running message
  ///
  /// In en, this message translates to:
  /// **'Recommended events are being updated. Please check again later.'**
  String get eventRefreshRunning;

  /// Recommended event refresh success message
  ///
  /// In en, this message translates to:
  /// **'Recommended events updated.'**
  String get eventRefreshSucceeded;

  /// Recommended event refresh success summary
  ///
  /// In en, this message translates to:
  /// **'Update completed: {successful}/{attempted} sources succeeded; {failed} failed.'**
  String eventRefreshSucceededSummary(int successful, int attempted, int failed);

  /// Label for eventSaved
  ///
  /// In en, this message translates to:
  /// **'✅ Event saved'**
  String get eventSaved;

  /// Label for eventSaveError
  ///
  /// In en, this message translates to:
  /// **'Activity name cannot be empty'**
  String get eventSaveError;

  /// Shown when an event cannot be saved
  ///
  /// In en, this message translates to:
  /// **'Could not save the event. Please try again later'**
  String get eventSaveFailed;

  /// Label for eventSessionCount
  ///
  /// In en, this message translates to:
  /// **'{count} sessions'**
  String eventSessionCount(int count);

  /// Label for editorSaved
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get editorSaved;

  /// Label for editorSavedOutsideFilter
  ///
  /// In en, this message translates to:
  /// **'Saved. This entry does not match the current filters.'**
  String get editorSavedOutsideFilter;

  /// Label for editorSavedRefreshFailed
  ///
  /// In en, this message translates to:
  /// **'The list could not be refreshed.'**
  String get editorSavedRefreshFailed;

  /// Label for calendarEditorAdvanced
  ///
  /// In en, this message translates to:
  /// **'Advanced options'**
  String get calendarEditorAdvanced;

  /// Label for Detailed activities
  ///
  /// In en, this message translates to:
  /// **'Detailed activities'**
  String get eventSub;

  /// Label for findRecommendedEvent
  ///
  /// In en, this message translates to:
  /// **'Find an event'**
  String get findRecommendedEvent;

  /// Label for findRecommendedPlace
  ///
  /// In en, this message translates to:
  /// **'Find a place'**
  String get findRecommendedPlace;

  /// Label for multiDayEvent
  ///
  /// In en, this message translates to:
  /// **'{count} consecutive days'**
  String multiDayEvent(int count);

  /// Label for noEventsToUpload
  ///
  /// In en, this message translates to:
  /// **'❌ No events to upload'**
  String get noEventsToUpload;

  /// ==========================================================================
  ///
  /// In en, this message translates to:
  /// **'pageRecommendEvent'**
  String get pageRecommendEvent;

  /// Label for personalEvent
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get personalEvent;

  /// Label for recommendEvent
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get recommendEvent;

  /// Label for recommendEventZero
  ///
  /// In en, this message translates to:
  /// **'No event'**
  String get recommendEventZero;

  /// Label for recommendPlaces
  ///
  /// In en, this message translates to:
  /// **'Attractions'**
  String get recommendPlaces;

  /// Label for recommendPlacesZero
  ///
  /// In en, this message translates to:
  /// **'No recommended places at the moment'**
  String get recommendPlacesZero;

  /// Label for vendor active activities
  ///
  /// In en, this message translates to:
  /// **'Active activities'**
  String get vendorActiveActivities;

  /// Label for vendor active attractions
  ///
  /// In en, this message translates to:
  /// **'Active attractions'**
  String get vendorActiveAttractions;

  /// Vendor active content mix
  ///
  /// In en, this message translates to:
  /// **'{activities} active activities · {attractions} active attractions'**
  String vendorActivityAttractionMix(int activities, int attractions);

  /// Label for vendor activity label
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get vendorActivityLabel;

  /// Label for vendor all activities
  ///
  /// In en, this message translates to:
  /// **'All submissions'**
  String get vendorAllActivities;

  /// Short label for all submissions
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get vendorAllShort;

  /// Successful navigation/map launch count
  ///
  /// In en, this message translates to:
  /// **'Navigation clicks'**
  String get vendorAnalyticsCardClicks;

  /// Label for vendor analytics days
  ///
  /// In en, this message translates to:
  /// **'Analytics days (0 = none)'**
  String get vendorAnalyticsDays;

  /// No description provided for @vendorAnalyticsDescription.
  ///
  /// In en, this message translates to:
  /// **'Interactions with your activities and attractions during the latest {days} days.'**
  String vendorAnalyticsDescription(int days);

  /// Label for vendor analytics dislikes
  ///
  /// In en, this message translates to:
  /// **'Dislikes'**
  String get vendorAnalyticsDislikes;

  /// Label for vendor analytics empty
  ///
  /// In en, this message translates to:
  /// **'Performance data appears after people discover and interact with your public content.'**
  String get vendorAnalyticsEmpty;

  /// Label for vendor analytics likes
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get vendorAnalyticsLikes;

  /// Label for vendor analytics page views
  ///
  /// In en, this message translates to:
  /// **'Page views'**
  String get vendorAnalyticsPageViews;

  /// Label for vendor analytics registration clicks
  ///
  /// In en, this message translates to:
  /// **'Registration clicks'**
  String get vendorAnalyticsRegistrationClicks;

  /// Label for vendor analytics saves
  ///
  /// In en, this message translates to:
  /// **'Saves'**
  String get vendorAnalyticsSaves;

  /// Label for vendor analytics title
  ///
  /// In en, this message translates to:
  /// **'Performance analytics'**
  String get vendorAnalyticsTitle;

  /// Label for vendor attraction label
  ///
  /// In en, this message translates to:
  /// **'Attraction'**
  String get vendorAttractionLabel;

  /// Label for vendor attraction submission guide title
  ///
  /// In en, this message translates to:
  /// **'Help people discover your attraction'**
  String get vendorAttractionSubmissionGuideTitle;

  /// Vendor content click-through rate
  ///
  /// In en, this message translates to:
  /// **'View-to-click'**
  String get vendorClickThroughRate;

  /// Label for vendor content mix title
  ///
  /// In en, this message translates to:
  /// **'Content overview'**
  String get vendorContentMixTitle;

  /// Label for vendor create account action
  ///
  /// In en, this message translates to:
  /// **'Create an organizer account'**
  String get vendorCreateAccountAction;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Put your event on attendees’ calendars'**
  String get vendorRecruitmentHeadline;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Attendees can save it, plan their day and register on your site. Keep your existing registration system.'**
  String get vendorRecruitmentBenefit;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Submitting for review does not publish your event. Review checks completeness; it does not grant permission to use materials.'**
  String get vendorRecruitmentReview;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Once your account is approved, sign in and visit the Submission Center to add your first event.'**
  String get vendorRecruitmentAfterApproval;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Preview a sample listing'**
  String get vendorListingExampleAction;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Sample event · Weekend Makers’ Market'**
  String get vendorExampleActivity;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'This sample requires no sign-in. It won’t save anything, change your calendar or open a registration site.'**
  String get vendorExampleNotice;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Save the event'**
  String get vendorExampleSave;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Keep an event you’re interested in for later.'**
  String get vendorExampleSaveHint;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Put the event’s date and time on your own calendar.'**
  String get vendorExampleCalendarHint;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Register on the organizer’s site'**
  String get vendorExampleOriginalSite;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Use the organizer’s link to register on their site.'**
  String get vendorExampleOriginalSiteHint;

  /// Organizer recruitment and sample listing
  ///
  /// In en, this message translates to:
  /// **'Go to the Submission Center'**
  String get vendorOpenSubmissionCenter;

  /// Label for vendor create account description
  ///
  /// In en, this message translates to:
  /// **'Create an account so people can add your activities and attractions to their calendar, navigate, save them and follow your external registration link. You can keep details current and measure engagement.'**
  String get vendorCreateAccountDescription;

  /// Label for vendor create account title
  ///
  /// In en, this message translates to:
  /// **'Organizing an event?'**
  String get vendorCreateAccountTitle;

  /// Label for vendor dashboard load failed
  ///
  /// In en, this message translates to:
  /// **'Organizer information could not be loaded.'**
  String get vendorDashboardLoadFailed;

  /// Label for vendor dashboard subtitle
  ///
  /// In en, this message translates to:
  /// **'Manage submissions and review, then improve content using views, saves, navigation and external registration-link clicks.'**
  String get vendorDashboardSubtitle;

  /// Label for vendor dashboard title
  ///
  /// In en, this message translates to:
  /// **'Organizer workspace'**
  String get vendorDashboardTitle;

  /// Label for vendor manage activities
  ///
  /// In en, this message translates to:
  /// **'Manage activities'**
  String get vendorManageActivities;

  /// Label for vendor manage attractions
  ///
  /// In en, this message translates to:
  /// **'Manage attractions'**
  String get vendorManageAttractions;

  /// Short label for the vendor's own submissions
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get vendorMineShort;

  /// Label for vendor my submissions
  ///
  /// In en, this message translates to:
  /// **'My submissions'**
  String get vendorMySubmissions;

  /// Vendor next action message
  ///
  /// In en, this message translates to:
  /// **'Strengthen the opening description, highlights and image so planners know why to open it.'**
  String get vendorNextStepClickMessage;

  /// Vendor next action title
  ///
  /// In en, this message translates to:
  /// **'Turn views into interest'**
  String get vendorNextStepClickTitle;

  /// Vendor next action message
  ///
  /// In en, this message translates to:
  /// **'A clear title, cover image and city help people discover and understand your listing.'**
  String get vendorNextStepExposureMessage;

  /// Vendor next action title
  ///
  /// In en, this message translates to:
  /// **'Make the first impression count'**
  String get vendorNextStepExposureTitle;

  /// Vendor next action message
  ///
  /// In en, this message translates to:
  /// **'Start with one complete activity: add an accurate date, place, image and registration link.'**
  String get vendorNextStepFirstMessage;

  /// Vendor next action title
  ///
  /// In en, this message translates to:
  /// **'Publish your first listing'**
  String get vendorNextStepFirstTitle;

  /// Vendor next action message
  ///
  /// In en, this message translates to:
  /// **'Keep dates and availability current, then use the conversion rates to improve the next listing.'**
  String get vendorNextStepGrowingMessage;

  /// Vendor next action title
  ///
  /// In en, this message translates to:
  /// **'Your content is creating action'**
  String get vendorNextStepGrowingTitle;

  /// Vendor next action message
  ///
  /// In en, this message translates to:
  /// **'Check that the registration URL and call to action are clear and still available.'**
  String get vendorNextStepRegistrationMessage;

  /// Vendor next action title
  ///
  /// In en, this message translates to:
  /// **'Make registration easier'**
  String get vendorNextStepRegistrationTitle;

  /// Vendor next action message
  ///
  /// In en, this message translates to:
  /// **'You can track the result here. Once approved, everyone can discover it while planning.'**
  String get vendorNextStepReviewMessage;

  /// Vendor next action title
  ///
  /// In en, this message translates to:
  /// **'Your submission is being reviewed'**
  String get vendorNextStepReviewTitle;

  /// No description provided for @vendorPendingReviewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} submissions awaiting review'**
  String vendorPendingReviewCount(int count);

  /// Vendor pending review guidance
  ///
  /// In en, this message translates to:
  /// **'Review status is kept here. Published listings become visible to everyone.'**
  String get vendorPendingReviewHint;

  /// No description provided for @vendorPositiveActions.
  ///
  /// In en, this message translates to:
  /// **'{count} saves and likes'**
  String vendorPositiveActions(int count);

  /// Vendor review status mix
  ///
  /// In en, this message translates to:
  /// **'{published} public · {pending} awaiting review'**
  String vendorPublishedPendingMix(int published, int pending);

  /// Label for vendor quality city
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get vendorQualityCity;

  /// Label for vendor quality date
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get vendorQualityDate;

  /// Label for vendor quality description
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get vendorQualityDescription;

  /// Label for vendor quality link
  ///
  /// In en, this message translates to:
  /// **'Registration link'**
  String get vendorQualityLink;

  /// Label for vendor quality location
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get vendorQualityLocation;

  /// Label for vendor quality name
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get vendorQualityName;

  /// Vendor submission quality progress
  ///
  /// In en, this message translates to:
  /// **'Submission completeness: {count} of {total}'**
  String vendorQualityProgress(int count, int total);

  /// No description provided for @vendorQuarterlyPrice.
  ///
  /// In en, this message translates to:
  /// **'NT\${price} / quarter'**
  String vendorQuarterlyPrice(int price);

  /// Label for vendor recent submissions empty
  ///
  /// In en, this message translates to:
  /// **'No submissions yet. Add your first activity or attraction.'**
  String get vendorRecentSubmissionsEmpty;

  /// Label for vendor recent submissions title
  ///
  /// In en, this message translates to:
  /// **'Recent submissions'**
  String get vendorRecentSubmissionsTitle;

  /// Label for vendor registration analytics
  ///
  /// In en, this message translates to:
  /// **'Track views, saves, navigation and external registration clicks'**
  String get vendorRegistrationAnalytics;

  /// Label for vendor registration description
  ///
  /// In en, this message translates to:
  /// **'More than a listing: people can add your activities and attractions to their calendar, navigate and save them, then follow your link to an external registration page.'**
  String get vendorRegistrationDescription;

  /// Label for vendor registration free start
  ///
  /// In en, this message translates to:
  /// **'Start with the free organizer plan'**
  String get vendorRegistrationFreeStart;

  /// Vendor registration click conversion rate
  ///
  /// In en, this message translates to:
  /// **'Click-to-registration'**
  String get vendorRegistrationRate;

  /// Label for vendor registration title
  ///
  /// In en, this message translates to:
  /// **'Organizer account'**
  String get vendorRegistrationTitle;

  /// Label for vendor submission benefit manage
  ///
  /// In en, this message translates to:
  /// **'Manage your own information'**
  String get vendorSubmissionBenefitManage;

  /// Label for vendor submission benefit reach
  ///
  /// In en, this message translates to:
  /// **'Join people’s planning flow'**
  String get vendorSubmissionBenefitReach;

  /// Label for vendor submission benefit review
  ///
  /// In en, this message translates to:
  /// **'Clear review status'**
  String get vendorSubmissionBenefitReview;

  /// Label for vendor submission description
  ///
  /// In en, this message translates to:
  /// **'Publish activities and attractions where people plan their time. Keep ownership and update your listing after review.'**
  String get vendorSubmissionDescription;

  /// Label for vendor submission guide description
  ///
  /// In en, this message translates to:
  /// **'Add an accurate date, place, organizer and registration link. Your submission becomes public after review; later edits return it for review.'**
  String get vendorSubmissionGuideDescription;

  /// Label for vendor submission guide title
  ///
  /// In en, this message translates to:
  /// **'Help people discover your activity'**
  String get vendorSubmissionGuideTitle;

  /// Label for vendor submission center
  ///
  /// In en, this message translates to:
  /// **'Submission center'**
  String get vendorSubmissionTitle;

  /// Label for vendor submit activity
  ///
  /// In en, this message translates to:
  /// **'Submit activity'**
  String get vendorSubmitActivity;

  /// Label for vendor submit attraction
  ///
  /// In en, this message translates to:
  /// **'Submit attraction'**
  String get vendorSubmitAttraction;

  /// Short label for submitting vendor content
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get vendorSubmitShort;

  /// Label for vendor untitled submission
  ///
  /// In en, this message translates to:
  /// **'Untitled submission'**
  String get vendorUntitledSubmission;

  /// Open the recommendation page to view hidden results
  ///
  /// In en, this message translates to:
  /// **'View {count} more recommendations'**
  String viewRemainingRecommendations(int count);

  /// Label for weekendEvent
  ///
  /// In en, this message translates to:
  /// **'Weekend event'**
  String get weekendEvent;

  /// Label for city
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// Label for country
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// Label for countryAustralia
  ///
  /// In en, this message translates to:
  /// **'Australia'**
  String get countryAustralia;

  /// Label for countryCanada
  ///
  /// In en, this message translates to:
  /// **'Canada'**
  String get countryCanada;

  /// Label for countryChina
  ///
  /// In en, this message translates to:
  /// **'China'**
  String get countryChina;

  /// Label for countryFrance
  ///
  /// In en, this message translates to:
  /// **'France'**
  String get countryFrance;

  /// Label for countryGermany
  ///
  /// In en, this message translates to:
  /// **'Germany'**
  String get countryGermany;

  /// Label for countryHongKong
  ///
  /// In en, this message translates to:
  /// **'Hong Kong'**
  String get countryHongKong;

  /// Label for countryIndia
  ///
  /// In en, this message translates to:
  /// **'India'**
  String get countryIndia;

  /// Label for countryIndonesia
  ///
  /// In en, this message translates to:
  /// **'Indonesia'**
  String get countryIndonesia;

  /// Label for countryItaly
  ///
  /// In en, this message translates to:
  /// **'Italy'**
  String get countryItaly;

  /// Label for countryJapan
  ///
  /// In en, this message translates to:
  /// **'Japan'**
  String get countryJapan;

  /// Label for countryMacau
  ///
  /// In en, this message translates to:
  /// **'Macau'**
  String get countryMacau;

  /// Label for countryMalaysia
  ///
  /// In en, this message translates to:
  /// **'Malaysia'**
  String get countryMalaysia;

  /// Label for countryNetherlands
  ///
  /// In en, this message translates to:
  /// **'Netherlands'**
  String get countryNetherlands;

  /// Label for countryNewZealand
  ///
  /// In en, this message translates to:
  /// **'New Zealand'**
  String get countryNewZealand;

  /// Label for countryPhilippines
  ///
  /// In en, this message translates to:
  /// **'Philippines'**
  String get countryPhilippines;

  /// Label for countrySingapore
  ///
  /// In en, this message translates to:
  /// **'Singapore'**
  String get countrySingapore;

  /// Label for countrySouthKorea
  ///
  /// In en, this message translates to:
  /// **'South Korea'**
  String get countrySouthKorea;

  /// Label for countrySpain
  ///
  /// In en, this message translates to:
  /// **'Spain'**
  String get countrySpain;

  /// Label for countrySwitzerland
  ///
  /// In en, this message translates to:
  /// **'Switzerland'**
  String get countrySwitzerland;

  /// Label for countryTaiwan
  ///
  /// In en, this message translates to:
  /// **'Taiwan'**
  String get countryTaiwan;

  /// Label for countryThailand
  ///
  /// In en, this message translates to:
  /// **'Thailand'**
  String get countryThailand;

  /// Label for countryUnitedArabEmirates
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates'**
  String get countryUnitedArabEmirates;

  /// Label for countryUnitedKingdom
  ///
  /// In en, this message translates to:
  /// **'United Kingdom'**
  String get countryUnitedKingdom;

  /// Label for countryUnitedStates
  ///
  /// In en, this message translates to:
  /// **'United States'**
  String get countryUnitedStates;

  /// Label for countryVietnam
  ///
  /// In en, this message translates to:
  /// **'Vietnam'**
  String get countryVietnam;

  /// Label for excelColumnHeaderCity
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get excelColumnHeaderCity;

  /// Label for excelColumnHeaderLocation
  ///
  /// In en, this message translates to:
  /// **'Location____________________'**
  String get excelColumnHeaderLocation;

  /// Label for location
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// Label for mapCoordinateBackfill
  ///
  /// In en, this message translates to:
  /// **'Fill map coordinates'**
  String get mapCoordinateBackfill;

  /// Label for mapCoordinateBackfillFailed
  ///
  /// In en, this message translates to:
  /// **'Could not fill map coordinates. Try again later.'**
  String get mapCoordinateBackfillFailed;

  /// No description provided for @mapCoordinateBackfillResult.
  ///
  /// In en, this message translates to:
  /// **'Saved {saved}; {remaining} remaining; coverage {coverage}%.'**
  String mapCoordinateBackfillResult(int saved, int remaining, String coverage);

  /// Label for openMap
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get openMap;

  /// Opens the event's external link.
  ///
  /// In en, this message translates to:
  /// **'Open link'**
  String get openEventLink;

  /// Label for selectCity
  ///
  /// In en, this message translates to:
  /// **'Select city'**
  String get selectCity;

  /// Label for switchToMap
  ///
  /// In en, this message translates to:
  /// **'Switch to map'**
  String get switchToMap;

  /// Label for weatherClear
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get weatherClear;

  /// Label for weatherDrizzle
  ///
  /// In en, this message translates to:
  /// **'Drizzle'**
  String get weatherDrizzle;

  /// Weather forecast dialog title
  ///
  /// In en, this message translates to:
  /// **'Weather forecast'**
  String get weatherForecast;

  /// Maximum weather temperature label
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get weatherMaximum;

  /// Minimum weather temperature label
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get weatherMinimum;

  /// Label for weatherMist
  ///
  /// In en, this message translates to:
  /// **'Mist'**
  String get weatherMist;

  /// Label for weatherRain
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get weatherRain;

  /// Label for weatherSnow
  ///
  /// In en, this message translates to:
  /// **'Snow'**
  String get weatherSnow;

  /// Weather temperature label
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get weatherTemperature;

  /// Label for weatherThunderstorm
  ///
  /// In en, this message translates to:
  /// **'Thunderstorm'**
  String get weatherThunderstorm;

  /// Memory record in the schedule completion summary
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get eventMemory;

  /// Label for memoryAdd
  ///
  /// In en, this message translates to:
  /// **'Add Memory'**
  String get memoryAdd;

  /// Label for addRecordToMemoryHint
  ///
  /// In en, this message translates to:
  /// **'Add this record to memories'**
  String get addRecordToMemoryHint;

  /// Label for expandToAddRecordHint
  ///
  /// In en, this message translates to:
  /// **'Expand to add a record'**
  String get expandToAddRecordHint;

  /// Label for memoryAddError
  ///
  /// In en, this message translates to:
  /// **'Do you want to add the memory again'**
  String get memoryAddError;

  /// Title for replacing a memory copied from a calendar event
  ///
  /// In en, this message translates to:
  /// **'Overwrite the existing memory?'**
  String get calendarMemoryOverwriteTitle;

  /// Confirm adding a new memory
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get calendarMemoryCreateAction;

  /// Confirm replacing the existing memory
  ///
  /// In en, this message translates to:
  /// **'Overwrite memory'**
  String get calendarMemoryOverwriteAction;

  /// Explains that copying to memories does not modify or complete the original event
  ///
  /// In en, this message translates to:
  /// **'This won’t change the original calendar event or mark it complete.'**
  String get calendarMemorySourceUnchanged;

  /// Lists fields replaced when an existing memory is overwritten
  ///
  /// In en, this message translates to:
  /// **'The event’s title, dates and times, location, notes, tags, photo, link and sub-events for the selected day will replace those in the existing memory. Edits to those fields in the memory will be lost.'**
  String get calendarMemoryOverwriteDetails;

  /// Shown when checking the existence of a single calendar memory fails
  ///
  /// In en, this message translates to:
  /// **'Could not check whether this event is already in Memories. Nothing was saved.'**
  String get calendarMemoryLookupFailed;

  /// Shown after an existing calendar memory was overwritten
  ///
  /// In en, this message translates to:
  /// **'Memory updated.'**
  String get calendarMemoryUpdated;

  /// Label for memoryAdd ok
  ///
  /// In en, this message translates to:
  /// **'✅ Memory Added'**
  String get memoryAddOk;

  /// Label for memoryCountForDay
  ///
  /// In en, this message translates to:
  /// **'{count} memories'**
  String memoryCountForDay(int count);

  /// Label for memoryCountForMonth
  ///
  /// In en, this message translates to:
  /// **'{count} this month'**
  String memoryCountForMonth(int count);

  /// Summary of loaded memory journey
  ///
  /// In en, this message translates to:
  /// **'{memoryCount} loaded memories across {dayCount} days and {cityCount} cities'**
  String memoryJourneySummary(int memoryCount, int dayCount, int cityCount);

  /// Label for memoryTrace
  ///
  /// In en, this message translates to:
  /// **'Memory Trace'**
  String get memoryTrace;

  /// Label for memoryTraceZero
  ///
  /// In en, this message translates to:
  /// **'Go add some memories!'**
  String get memoryTraceZero;

  /// Shown when there are no memories matching the current filter
  ///
  /// In en, this message translates to:
  /// **'No memories match these filters.'**
  String get memoryNoFilterResults;

  /// Heading of the memory city list next to the map
  ///
  /// In en, this message translates to:
  /// **'Memories by city'**
  String get memoryMapCities;

  /// Guidance when the memory map has no cities for the current filters
  ///
  /// In en, this message translates to:
  /// **'No cities match these filters. Try adjusting your search or dates.'**
  String get memoryMapNoCities;

  /// Shown when the next page of memories cannot be loaded
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the next page.'**
  String get memoryNextPageFailed;

  /// Shown when a memory entry has no associated photo
  ///
  /// In en, this message translates to:
  /// **'No photo attached'**
  String get memoryNoPhoto;

  /// Add a photo to the memory draft
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get memoryPhotoAdd;

  /// Pick a replacement for the current memory draft photo
  ///
  /// In en, this message translates to:
  /// **'Replace photo'**
  String get memoryPhotoReplace;

  /// Remove the photo from the draft only
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get memoryPhotoRemove;

  /// Title of the gallery selection confirmation
  ///
  /// In en, this message translates to:
  /// **'Preview new photo'**
  String get memoryPhotoPreviewTitle;

  /// Use the previewed photo in the draft
  ///
  /// In en, this message translates to:
  /// **'Use this photo'**
  String get memoryPhotoUse;

  /// A selected or existing draft photo could not be displayed
  ///
  /// In en, this message translates to:
  /// **'Could not read this photo.'**
  String get memoryPhotoReadFailed;

  /// Protect an existing photo when the editor only has a projected row
  ///
  /// In en, this message translates to:
  /// **'The original photo was not loaded. Reopen the memory before saving to keep its photo.'**
  String get memoryPhotoMissingOriginal;

  /// Label for accountAlreadyExists
  ///
  /// In en, this message translates to:
  /// **'Account already exists'**
  String get accountAlreadyExists;

  /// Label for accountCreate
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get accountCreate;

  /// Tooltip for changing an account image
  ///
  /// In en, this message translates to:
  /// **'Change account image'**
  String get changeAccountImage;

  /// Tooltip for creating an accounting account
  ///
  /// In en, this message translates to:
  /// **'Create accounting account'**
  String get createAccountingAccount;

  /// Tooltip for creating a points account
  ///
  /// In en, this message translates to:
  /// **'Create points account'**
  String get createPointsAccount;

  /// Label for accountDefault
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get accountDefault;

  /// No description provided for @accountDeleteConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String accountDeleteConfirmation(String name);

  /// Label for accountingSpeechHint
  ///
  /// In en, this message translates to:
  /// **'For example: add/subtract an amount'**
  String get accountingSpeechHint;

  /// Label for accountingSpeechExample
  ///
  /// In en, this message translates to:
  /// **'Tap to speak, for example: lunch expense 120; salary income 30,000'**
  String get accountingSpeechExample;

  /// Shown when there are no accounts to select
  ///
  /// In en, this message translates to:
  /// **'No account has been created yet. Create one before selecting it.'**
  String get accountListEmpty;

  /// Label for ledgerAccountOverviewEmpty
  ///
  /// In en, this message translates to:
  /// **'You don’t have any accounts in this category yet.'**
  String get ledgerAccountOverviewEmpty;

  /// Label for ledgerAccountSearchEmpty
  ///
  /// In en, this message translates to:
  /// **'No accounts match your search. Try another keyword.'**
  String get ledgerAccountSearchEmpty;

  /// Shown when the account selector cannot load accounts
  ///
  /// In en, this message translates to:
  /// **'Could not load the account list. Please try again later'**
  String get accountListLoadFailed;

  /// Shown when the account for a quick accounting entry cannot be found
  ///
  /// In en, this message translates to:
  /// **'This account could not be found. Please select an account again.'**
  String get ledgerQuickAccountMissing;

  /// Exports all memories available to this account in the cloud, with a date limit of 29 days ago through two years from today
  ///
  /// In en, this message translates to:
  /// **'Exports cloud memories dated from 29 days ago through two years from today.'**
  String get memoryExportCloudScope;

  /// Exports all memories available to this account on this device, with no date limit
  ///
  /// In en, this message translates to:
  /// **'Exports all memories available to this account on this device, with no date limit.'**
  String get memoryExportDeviceScope;

  /// Explains that filters on the memory list do not affect Excel export
  ///
  /// In en, this message translates to:
  /// **'Current search, city and date filters do not apply.'**
  String get memoryExportFiltersIgnored;

  /// Warns that a memory Excel export is not a complete backup
  ///
  /// In en, this message translates to:
  /// **'This Excel file is not a complete backup.'**
  String get memoryExportNotBackup;

  /// Shown when there are no memories in the export scope
  ///
  /// In en, this message translates to:
  /// **'No memories to export.'**
  String get memoryExportEmpty;

  /// Label for accountMaster
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get accountMaster;

  /// Label for accountName
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get accountName;

  /// Label for accountNew
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get accountNew;

  /// Label for accountPersonal
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get accountPersonal;

  /// Label for accountProject
  ///
  /// In en, this message translates to:
  /// **'Journey'**
  String get accountProject;

  /// Label for accountRecords
  ///
  /// In en, this message translates to:
  /// **'Account Records'**
  String get accountRecords;

  /// Label for accountSwitchCurrency
  ///
  /// In en, this message translates to:
  /// **'Switch currency'**
  String get accountSwitchCurrency;

  /// Currency column title
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// Label for editRecord
  ///
  /// In en, this message translates to:
  /// **'Edit record'**
  String get editRecord;

  /// Hint for connecting money and points accounts
  ///
  /// In en, this message translates to:
  /// **'Choose money and points accounts to review your day in one step.'**
  String get homeInsightConnectAccounts;

  /// Label for quickAddAccounting
  ///
  /// In en, this message translates to:
  /// **'Quick money entry'**
  String get quickAddAccounting;

  /// Label for record all categories
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get recordAllCategories;

  /// Label for recordCategoryArts
  ///
  /// In en, this message translates to:
  /// **'Arts'**
  String get recordCategoryArts;

  /// Label for record category bonus
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get recordCategoryBonus;

  /// Label for recordCategoryClothing
  ///
  /// In en, this message translates to:
  /// **'Clothing'**
  String get recordCategoryClothing;

  /// Label for recordCategoryEducation
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get recordCategoryEducation;

  /// Label for recordCategoryEntertainment
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get recordCategoryEntertainment;

  /// Label for recordCategoryFitness
  ///
  /// In en, this message translates to:
  /// **'Fitness'**
  String get recordCategoryFitness;

  /// Label for recordCategoryFood
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get recordCategoryFood;

  /// Label for recordCategoryHousing
  ///
  /// In en, this message translates to:
  /// **'Housing'**
  String get recordCategoryHousing;

  /// Label for recordCategoryIntelligence
  ///
  /// In en, this message translates to:
  /// **'Intelligence'**
  String get recordCategoryIntelligence;

  /// Label for record category investment income
  ///
  /// In en, this message translates to:
  /// **'Investment income'**
  String get recordCategoryInvestmentIncome;

  /// Label for record category other income
  ///
  /// In en, this message translates to:
  /// **'Other income'**
  String get recordCategoryOtherIncome;

  /// Label for record category refund
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get recordCategoryRefund;

  /// Record category always included regardless of date
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get recordCategoryReserved;

  /// Label for record category salary
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get recordCategorySalary;

  /// Label for recordCategoryTransportation
  ///
  /// In en, this message translates to:
  /// **'Transportation'**
  String get recordCategoryTransportation;

  /// Label for recordCategoryUncategorized
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get recordCategoryUncategorized;

  /// Label for recordCategoryVirtue
  ///
  /// In en, this message translates to:
  /// **'Virtue'**
  String get recordCategoryVirtue;

  /// Label for recordDate
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get recordDate;

  /// Label for ledgerSummaryTitle
  ///
  /// In en, this message translates to:
  /// **'Period summary'**
  String get ledgerSummaryTitle;

  /// Label for ledgerSummaryScope
  ///
  /// In en, this message translates to:
  /// **'Totals include all matching records, not just the loaded page.'**
  String get ledgerSummaryScope;

  /// Label for ledgerUndated
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get ledgerUndated;

  /// Label for record net change
  ///
  /// In en, this message translates to:
  /// **'Net change'**
  String get recordNetChange;

  /// Label for recordPleaseConfirm
  ///
  /// In en, this message translates to:
  /// **'Please confirm'**
  String get recordPleaseConfirm;

  /// Tooltip on editable record rows in the voice-entry confirmation dialog, excluding action buttons.
  ///
  /// In en, this message translates to:
  /// **'Click or tap to edit this entry'**
  String get tapToEditRecordHint;

  /// Label for recordPrimaryCategory
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get recordPrimaryCategory;

  /// Label for record search hint
  ///
  /// In en, this message translates to:
  /// **'Search description or subcategory'**
  String get recordSearchHint;

  /// Label for recordSecondaryCategory
  ///
  /// In en, this message translates to:
  /// **'Custom subcategory (optional)'**
  String get recordSecondaryCategory;

  /// Label for recordSubmit
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get recordSubmit;

  /// Label for the record time
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get recordTime;

  /// Label for recordValue
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get recordValue;

  /// Label for selectAccount
  ///
  /// In en, this message translates to:
  /// **'Select account'**
  String get selectAccount;

  /// Label for todayIncomeExpense
  ///
  /// In en, this message translates to:
  /// **'Today\'s Net'**
  String get todayIncomeExpense;

  /// Deduct points when completing an event
  ///
  /// In en, this message translates to:
  /// **'Deduct points'**
  String get eventPointDecrease;

  /// Increase points when completing an event
  ///
  /// In en, this message translates to:
  /// **'Add points'**
  String get eventPointIncrease;

  /// Label for group point accounts
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get pointGroup;

  /// Label for PointsRecord
  ///
  /// In en, this message translates to:
  /// **'Points Record'**
  String get pointsRecord;

  /// Label for pointsSpeechHint
  ///
  /// In en, this message translates to:
  /// **'For example: add/subtract points'**
  String get pointsSpeechHint;

  /// Label for pointsSpeechExample
  ///
  /// In en, this message translates to:
  /// **'Tap to speak, for example: exercise plus 10 points; late minus 2 points'**
  String get pointsSpeechExample;

  /// Label for pointsUnit
  ///
  /// In en, this message translates to:
  /// **'points'**
  String get pointsUnit;

  /// Label for quickAddPoints
  ///
  /// In en, this message translates to:
  /// **'Quick points entry'**
  String get quickAddPoints;

  /// Label for todayPoints
  ///
  /// In en, this message translates to:
  /// **'Today\'s Points'**
  String get todayPoints;

  /// Total points of the selected account
  ///
  /// In en, this message translates to:
  /// **'Total Points'**
  String get totalPoints;

  /// Label for activeQuestion
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeQuestion;

  /// Label for addQuestion
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get addQuestion;

  /// Label for adminQuestionBank
  ///
  /// In en, this message translates to:
  /// **'Admin question bank'**
  String get adminQuestionBank;

  /// Label for allQuestionStatuses
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get allQuestionStatuses;

  /// Label for completedGrammarQuestion
  ///
  /// In en, this message translates to:
  /// **'Complete question with the answer (for example, We are young)'**
  String get completedGrammarQuestion;

  /// Label for customQuestionGroup
  ///
  /// In en, this message translates to:
  /// **'+ Create a new category'**
  String get customQuestionGroup;

  /// Label for deactivateQuestion
  ///
  /// In en, this message translates to:
  /// **'Deactivate question'**
  String get deactivateQuestion;

  /// Label for duplicateQuestion
  ///
  /// In en, this message translates to:
  /// **'The same question and answer already exist in your selected question group.'**
  String get duplicateQuestion;

  /// Label for editQuestion
  ///
  /// In en, this message translates to:
  /// **'Edit question'**
  String get editQuestion;

  /// Label for Game
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get game;

  /// Label for game failed
  ///
  /// In en, this message translates to:
  /// **'Fail'**
  String get gameFailed;

  /// Label for game continue
  ///
  /// In en, this message translates to:
  /// **'Continue playing'**
  String get gameContinue;

  /// Label for gameChoose
  ///
  /// In en, this message translates to:
  /// **'Choose a game'**
  String get gameChoose;

  /// Label for gameManagement
  ///
  /// In en, this message translates to:
  /// **'Question & level management'**
  String get gameManagement;

  /// Label for gameProgressNote
  ///
  /// In en, this message translates to:
  /// **'Progress note'**
  String get gameProgressNote;

  /// Label for gameResumeUnknown
  ///
  /// In en, this message translates to:
  /// **'Older progress does not identify the original question bank. Select a game, bank and level to play.'**
  String get gameResumeUnknown;

  /// Label for gameSelectionExpired
  ///
  /// In en, this message translates to:
  /// **'This saved selection is no longer available. Choose a game, question bank and level again.'**
  String get gameSelectionExpired;

  /// Label for gameBankNotDownloaded
  ///
  /// In en, this message translates to:
  /// **'This question bank has not been downloaded to this device.'**
  String get gameBankNotDownloaded;

  /// Label for gameBankNoPlayable
  ///
  /// In en, this message translates to:
  /// **'There are no playable questions in this bank for this level.'**
  String get gameBankNoPlayable;

  /// Label for gameBankReadFailed
  ///
  /// In en, this message translates to:
  /// **'Could not read this question bank. Retry without changing your selection.'**
  String get gameBankReadFailed;

  /// Game level label
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get gameLevel;

  /// Label for gameRoundTryAgain
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get gameRoundTryAgain;

  /// Label for gameRoundBackToLevels
  ///
  /// In en, this message translates to:
  /// **'Return to level selection'**
  String get gameRoundBackToLevels;

  /// Label for gameRoundBonus
  ///
  /// In en, this message translates to:
  /// **'Bonus challenge'**
  String get gameRoundBonus;

  /// Label for gameRoundPracticeOnly
  ///
  /// In en, this message translates to:
  /// **'Offline practice · Not counted toward progress'**
  String get gameRoundPracticeOnly;

  /// Label for gameLevelPickerTitle
  ///
  /// In en, this message translates to:
  /// **'Choose a level'**
  String get gameLevelPickerTitle;

  /// Label for gameLevelBuiltIn
  ///
  /// In en, this message translates to:
  /// **'Built-in levels'**
  String get gameLevelBuiltIn;

  /// Label for gameLevelCurrent
  ///
  /// In en, this message translates to:
  /// **'Current selection'**
  String get gameLevelCurrent;

  /// Label for gameLevelLastPlayed
  ///
  /// In en, this message translates to:
  /// **'Last played'**
  String get gameLevelLastPlayed;

  /// Label for gameLevelLocked
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get gameLevelLocked;

  /// Label for gameLevelPassed
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get gameLevelPassed;

  /// Label for gameLevelCheckOnStart
  ///
  /// In en, this message translates to:
  /// **'Questions checked when you start'**
  String get gameLevelCheckOnStart;

  /// Label for gameLevelPlayable
  ///
  /// In en, this message translates to:
  /// **'Playable'**
  String get gameLevelPlayable;

  /// Empty game progress message
  ///
  /// In en, this message translates to:
  /// **'No game records'**
  String get gameNoRecords;

  /// Label for gameUnlockedLevels
  ///
  /// In en, this message translates to:
  /// **'Unlocked levels'**
  String get gameUnlockedLevels;

  /// Label for gameHistoryAttempts
  ///
  /// In en, this message translates to:
  /// **'Attempts'**
  String get gameHistoryAttempts;

  /// Label for gameHistoryPasses
  ///
  /// In en, this message translates to:
  /// **'Passes'**
  String get gameHistoryPasses;

  /// Label for gameHistoryBest
  ///
  /// In en, this message translates to:
  /// **'Best score'**
  String get gameHistoryBest;

  /// Label for gameHistoryScope
  ///
  /// In en, this message translates to:
  /// **'Summary covers only the records loaded below. Offline practice is not included.'**
  String get gameHistoryScope;

  /// Label for gameHistoryTitle
  ///
  /// In en, this message translates to:
  /// **'Play history'**
  String get gameHistoryTitle;

  /// Label for gameHistoryUnknownDate
  ///
  /// In en, this message translates to:
  /// **'Date not recorded'**
  String get gameHistoryUnknownDate;

  /// Label for gameHistoryAppendFailed
  ///
  /// In en, this message translates to:
  /// **'Could not load older records.'**
  String get gameHistoryAppendFailed;

  /// Label for game passed
  ///
  /// In en, this message translates to:
  /// **'Pass!'**
  String get gamePassed;

  /// Offer an optional language challenge after passing a puzzle
  ///
  /// In en, this message translates to:
  /// **'Would you like to play an optional language challenge?'**
  String get puzzleChallengePrompt;

  /// Label for gameProgressSummary
  ///
  /// In en, this message translates to:
  /// **'Passed {passed} of {total} levels'**
  String gameProgressSummary(int passed, int total);

  /// Label for gameRecentBestScore
  ///
  /// In en, this message translates to:
  /// **'Recent best {score}'**
  String gameRecentBestScore(String score);

  /// Label for gameRecentPracticeSummary
  ///
  /// In en, this message translates to:
  /// **'{attempts} recent attempts, {passed} passed'**
  String gameRecentPracticeSummary(int attempts, int passed);

  /// Game score label
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get gameScore;

  /// Game score value
  ///
  /// In en, this message translates to:
  /// **'Score: {score}'**
  String gameScoreValue(num score);

  /// Game start button label
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get gameStart;

  /// No description provided for @gameTitleScore.
  ///
  /// In en, this message translates to:
  /// **'{game} ({score}/100)'**
  String gameTitleScore(String game, num score);

  /// Label for grammarAnswerMustAppear
  ///
  /// In en, this message translates to:
  /// **'The complete question must contain the correct answer so the blank can be created automatically.'**
  String get grammarAnswerMustAppear;

  /// Label for grammarBaseWord
  ///
  /// In en, this message translates to:
  /// **'Base word (for example, head)'**
  String get grammarBaseWord;

  /// Label for grammarQuestionHelp
  ///
  /// In en, this message translates to:
  /// **'For grammar questions, enter a complete sentence such as We are young; are becomes the blank automatically. For the plural category, enter only head and heads.'**
  String get grammarQuestionHelp;

  /// Label for inactiveQuestion
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactiveQuestion;

  /// Label for japaneseTranslationQuestionHelp
  ///
  /// In en, this message translates to:
  /// **'Enter Japanese in Question and its translation in Correct answer. Create at least 3 questions in the same group.'**
  String get japaneseTranslationQuestionHelp;

  /// Label for koreanTranslationQuestionHelp
  ///
  /// In en, this message translates to:
  /// **'Enter Korean in Question and its translation in Correct answer. Create at least 3 questions in the same group.'**
  String get koreanTranslationQuestionHelp;

  /// Label for leaveGameConfirmation
  ///
  /// In en, this message translates to:
  /// **'Leave this game and return to the previous page?'**
  String get leaveGameConfirmation;

  /// Label for gameExitTitle
  ///
  /// In en, this message translates to:
  /// **'Leave this round?'**
  String get gameExitTitle;

  /// Label for gameExitKeepPlaying
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get gameExitKeepPlaying;

  /// Label for gameExitLeave
  ///
  /// In en, this message translates to:
  /// **'Leave round'**
  String get gameExitLeave;

  /// Label for gameExitRestartNotice
  ///
  /// In en, this message translates to:
  /// **'This round can’t be resumed. Next time, you’ll start the level from the beginning.'**
  String get gameExitRestartNotice;

  /// Round score unavailable in the exit dialog
  ///
  /// In en, this message translates to:
  /// **'Round score: —'**
  String get gameExitScoreUnavailable;

  /// Current score in the exit dialog
  ///
  /// In en, this message translates to:
  /// **'Round score: {score}'**
  String gameExitRoundScore(num score);

  /// Local question bank restriction
  ///
  /// In en, this message translates to:
  /// **'Local mode only uses your question bank on this device. The admin question bank is unavailable.'**
  String get localQuestionBankOnly;

  /// Label for monominoGameTitle
  ///
  /// In en, this message translates to:
  /// **'Monomino Game'**
  String get monominoGameTitle;

  /// Label for myQuestionBank
  ///
  /// In en, this message translates to:
  /// **'My question bank'**
  String get myQuestionBank;

  /// Label for myQuestionBankEmpty
  ///
  /// In en, this message translates to:
  /// **'Your question bank has no questions available for this level. Add a question first.'**
  String get myQuestionBankEmpty;

  /// Label for myQuestions
  ///
  /// In en, this message translates to:
  /// **'View my questions'**
  String get myQuestions;

  /// Guidance shown above personal question search
  ///
  /// In en, this message translates to:
  /// **'Search first; add a question when no result is found'**
  String get questionSearchGuidance;

  /// Home dashboard schedule navigation tooltip
  ///
  /// In en, this message translates to:
  /// **'Open the upcoming schedules section'**
  String get jumpToScheduleSection;

  /// Home dashboard accounting navigation tooltip
  ///
  /// In en, this message translates to:
  /// **'Open the accounting section'**
  String get jumpToAccountingSection;

  /// Home dashboard points navigation tooltip
  ///
  /// In en, this message translates to:
  /// **'Open the points section'**
  String get jumpToPointsSection;

  /// Label for newQuestionGroup
  ///
  /// In en, this message translates to:
  /// **'New category name'**
  String get newQuestionGroup;

  /// Label for noMyQuestions
  ///
  /// In en, this message translates to:
  /// **'You have not added any questions for this game yet.'**
  String get noMyQuestions;

  /// Label for polyominoGameTitle
  ///
  /// In en, this message translates to:
  /// **'Polyomino Game'**
  String get polyominoGameTitle;

  /// Label for puzzleMapTitle
  ///
  /// In en, this message translates to:
  /// **'Puzzle Map'**
  String get puzzleMapTitle;

  /// Label for question
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get question;

  /// Label for questionAdded
  ///
  /// In en, this message translates to:
  /// **'Question added to your question bank'**
  String get questionAdded;

  /// Label for question bank
  ///
  /// In en, this message translates to:
  /// **'Question bank'**
  String get questionBank;

  /// Shown when the selected shared question bank cannot start the game
  ///
  /// In en, this message translates to:
  /// **'The selected question bank does not have enough questions for this level.'**
  String get questionBankInsufficient;

  /// Label for questionDeactivated
  ///
  /// In en, this message translates to:
  /// **'Question deactivated.'**
  String get questionDeactivated;

  /// Label for questionDeleted
  ///
  /// In en, this message translates to:
  /// **'Question deleted'**
  String get questionDeleted;

  /// Label for questionExample
  ///
  /// In en, this message translates to:
  /// **'Question example'**
  String get questionExample;

  /// Label for questionGroup
  ///
  /// In en, this message translates to:
  /// **'Question group'**
  String get questionGroup;

  /// Label for questionGroupLevelNumber
  ///
  /// In en, this message translates to:
  /// **'Level number after the category (blank means 1)'**
  String get questionGroupLevelNumber;

  /// Label for questionGroupLevelRange
  ///
  /// In en, this message translates to:
  /// **'The level number must be between 1 and 30.'**
  String get questionGroupLevelRange;

  /// Shown when answer history prevents question deletion
  ///
  /// In en, this message translates to:
  /// **'This question has answer history and cannot be deleted. You can deactivate it instead.'**
  String get questionHasAnswersDeleteBlocked;

  /// Label for questionReactivated
  ///
  /// In en, this message translates to:
  /// **'Question reactivated.'**
  String get questionReactivated;

  /// Label for questionStatus
  ///
  /// In en, this message translates to:
  /// **'Question status'**
  String get questionStatus;

  /// Label for questionNotebookAnswers
  ///
  /// In en, this message translates to:
  /// **'Show or hide answers'**
  String get questionNotebookAnswers;

  /// Entry level is context, not a filter
  ///
  /// In en, this message translates to:
  /// **'Opened from level {level} · All levels are listed'**
  String questionNotebookLevel(int level);

  /// Label for questionDraftPreview
  ///
  /// In en, this message translates to:
  /// **'Draft preview'**
  String get questionDraftPreview;

  /// Label for questionDraftPreviewEmpty
  ///
  /// In en, this message translates to:
  /// **'Start entering the question or answer to see a preview.'**
  String get questionDraftPreviewEmpty;

  /// Label for questionEditorExamples
  ///
  /// In en, this message translates to:
  /// **'Writing tips and examples'**
  String get questionEditorExamples;

  /// Label for questionEditorOptionalFeedback
  ///
  /// In en, this message translates to:
  /// **'Optional feedback'**
  String get questionEditorOptionalFeedback;

  /// The level used to open the editor
  ///
  /// In en, this message translates to:
  /// **'Opened from level {level}'**
  String questionEditorEntryLevel(int level);

  /// Label for questionNotebookAllGroups
  ///
  /// In en, this message translates to:
  /// **'All groups'**
  String get questionNotebookAllGroups;

  /// Label for questionNotebookNoMatches
  ///
  /// In en, this message translates to:
  /// **'No questions match these filters'**
  String get questionNotebookNoMatches;

  /// Label for questionNotebookAppendFailed
  ///
  /// In en, this message translates to:
  /// **'Could not load the next page.'**
  String get questionNotebookAppendFailed;

  /// Label for questionStatusUpdateFailed
  ///
  /// In en, this message translates to:
  /// **'Question status could not be updated. Please try again.'**
  String get questionStatusUpdateFailed;

  /// Label for questionUpdated
  ///
  /// In en, this message translates to:
  /// **'Question updated'**
  String get questionUpdated;

  /// Label for reactivateQuestion
  ///
  /// In en, this message translates to:
  /// **'Reactivate question'**
  String get reactivateQuestion;

  /// Label for recordCategorySocial
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get recordCategorySocial;

  /// Public display name for the word collecting translation game
  ///
  /// In en, this message translates to:
  /// **'Word Collecting Adventure'**
  String get translationAdventureTitle;

  /// Label for scratchGameTitle
  ///
  /// In en, this message translates to:
  /// **'Block Commands'**
  String get scratchGameTitle;

  /// Label for scratchMazeTitle
  ///
  /// In en, this message translates to:
  /// **'Block Maze'**
  String get scratchMazeTitle;

  /// Label for sentenceOrWord
  ///
  /// In en, this message translates to:
  /// **'Complete word or correct sentence'**
  String get sentenceOrWord;

  /// Label for sentenceQuestionHelp
  ///
  /// In en, this message translates to:
  /// **'Enter a complete word or correct sentence, such as mother or I love apples. It will be split into rearrangeable parts automatically.'**
  String get sentenceQuestionHelp;

  /// Label for socialTitle
  ///
  /// In en, this message translates to:
  /// **'Social'**
  String get socialTitle;

  /// Label for speakingQuestionHelp
  ///
  /// In en, this message translates to:
  /// **'Enter the word or sentence the user should read aloud. Example: Nice to meet you.'**
  String get speakingQuestionHelp;

  /// Label for threeQuestionsRequired
  ///
  /// In en, this message translates to:
  /// **'This question bank needs at least 3 available questions for the current level.'**
  String get threeQuestionsRequired;

  /// Label for translationQuestionHelp
  ///
  /// In en, this message translates to:
  /// **'Enter the source text and its translation. Create at least 3 questions in the same group so the game can generate two incorrect choices.'**
  String get translationQuestionHelp;

  /// Label for translationTitle
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translationTitle;

  /// Label for wordSearchQuestionHelp
  ///
  /// In en, this message translates to:
  /// **'Enter an English word in Question and its meaning in Correct answer. Example: apple / 蘋果.'**
  String get wordSearchQuestionHelp;

  /// Label for wordSentenceBuilderTitle
  ///
  /// In en, this message translates to:
  /// **'Word and Sentence Builder'**
  String get wordSentenceBuilderTitle;

  /// Label for adminUserExistingPlans
  ///
  /// In en, this message translates to:
  /// **'Existing user pricing versions'**
  String get adminUserExistingPlans;

  /// Label for admin vendor existing plans
  ///
  /// In en, this message translates to:
  /// **'Existing pricing versions'**
  String get adminVendorExistingPlans;

  /// Label for attraction business hours
  ///
  /// In en, this message translates to:
  /// **'Business hours'**
  String get businessHours;

  /// Label for BusinessPlan
  ///
  /// In en, this message translates to:
  /// **'Business Plan'**
  String get businessPlan;

  /// Label for dataCleanupLocalExplanation
  ///
  /// In en, this message translates to:
  /// **'Device data is unlimited. You can clear all personal data stored on this device.'**
  String get dataCleanupLocalExplanation;

  /// Label for planTitle
  ///
  /// In en, this message translates to:
  /// **'Plan title'**
  String get planTitle;

  /// Label for selectTemplate
  ///
  /// In en, this message translates to:
  /// **'Select template'**
  String get selectTemplate;

  /// Label for untitledPlan
  ///
  /// In en, this message translates to:
  /// **'Untitled plan'**
  String get untitledPlan;

  /// No description provided for @vendorCurrentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan: {plan}'**
  String vendorCurrentPlan(String plan);

  /// Label for vendorPlanAnalyticsUnavailable
  ///
  /// In en, this message translates to:
  /// **'Analytics are not included in this plan'**
  String get vendorPlanAnalyticsUnavailable;

  /// No description provided for @vendorPlanAnalyticsDays.
  ///
  /// In en, this message translates to:
  /// **'Analytics for the latest {count} days'**
  String vendorPlanAnalyticsDays(int count);

  /// Label for vendor custom plan
  ///
  /// In en, this message translates to:
  /// **'Custom plan'**
  String get vendorPlanCustomName;

  /// Label for vendor free plan
  ///
  /// In en, this message translates to:
  /// **'Free plan'**
  String get vendorPlanFreeName;

  /// Label for vendor growth plan
  ///
  /// In en, this message translates to:
  /// **'Growth plan'**
  String get vendorPlanGrowthName;

  /// Label for vendor partner plan
  ///
  /// In en, this message translates to:
  /// **'Partner plan'**
  String get vendorPlanPartnerName;

  /// Label for vendor view plans
  ///
  /// In en, this message translates to:
  /// **'View plans'**
  String get vendorViewPlans;

  /// Private feature administration: privateFeatureAccessTitle
  ///
  /// In en, this message translates to:
  /// **'Private feature access'**
  String get privateFeatureAccessTitle;

  /// Private feature administration: privateFeatureStockForAdmins
  ///
  /// In en, this message translates to:
  /// **'Also allow other administrators to use Stock'**
  String get privateFeatureStockForAdmins;

  /// Private feature administration: privateFeatureHandbookForAdmins
  ///
  /// In en, this message translates to:
  /// **'Also allow other administrators to use Mina Handbook'**
  String get privateFeatureHandbookForAdmins;

  /// Private feature administration: privateFeatureAccessDescription
  ///
  /// In en, this message translates to:
  /// **'Only this account can change access. Other administrators can use their own handbook online; they cannot access yours.'**
  String get privateFeatureAccessDescription;

  /// Private feature administration: privateFeatureAccessSaveFailed
  ///
  /// In en, this message translates to:
  /// **'Could not save access. Please try again.'**
  String get privateFeatureAccessSaveFailed;

  /// Label for stock
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @stockClosingPrice.
  ///
  /// In en, this message translates to:
  /// **'Closing price: {value}'**
  String stockClosingPrice(String value);

  /// Stock page dashboard title
  ///
  /// In en, this message translates to:
  /// **'📊 Market dashboard'**
  String get stockDashboardTitle;

  /// Stock page foreign buy ranking title
  ///
  /// In en, this message translates to:
  /// **'Net foreign buy ranking'**
  String get stockForeignBuy;

  /// Stock page foreign sell ranking title
  ///
  /// In en, this message translates to:
  /// **'Net foreign sell ranking'**
  String get stockForeignSell;

  /// Stock section read timed out
  ///
  /// In en, this message translates to:
  /// **'Loading timed out. Please retry.'**
  String get stockReadTimeout;

  /// Stock snapshot read from Supabase
  ///
  /// In en, this message translates to:
  /// **'Cloud data'**
  String get stockSourceCloud;

  /// Stock snapshot read from the update server
  ///
  /// In en, this message translates to:
  /// **'Server data'**
  String get stockSourceBackend;

  /// Stock page initial load failure
  ///
  /// In en, this message translates to:
  /// **'Stock data could not be loaded. Please try again.'**
  String get stockLoadFailed;

  /// Label for stockNet
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get stockNet;

  /// Stock page empty state
  ///
  /// In en, this message translates to:
  /// **'No stock data is currently available.'**
  String get stockNoData;

  /// Load the latest stock data button
  ///
  /// In en, this message translates to:
  /// **'Load latest data'**
  String get stockRetry;

  /// Label for stockSelectDate
  ///
  /// In en, this message translates to:
  /// **'Stock date'**
  String get stockSelectDate;

  /// Stock page thousand lots unit
  ///
  /// In en, this message translates to:
  /// **' thousand lots'**
  String get stockThousandLots;

  /// No description provided for @stockTradingVolume.
  ///
  /// In en, this message translates to:
  /// **'Trading volume: {value} lots'**
  String stockTradingVolume(String value);

  /// Stock page background update failure status
  ///
  /// In en, this message translates to:
  /// **'The stock update failed. The last available data is still displayed.'**
  String get stockUpdateFailed;

  /// Stock page background update status
  ///
  /// In en, this message translates to:
  /// **'Stock data and model are updating. New results will appear automatically.'**
  String get stockUpdateInProgress;

  /// Stock page background update success status
  ///
  /// In en, this message translates to:
  /// **'Stock data and model update completed.'**
  String get stockUpdateSucceeded;

  /// Label for Feedback
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get feedback;

  /// Label for feedbackContent
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get feedbackContent;

  /// No description provided for @feedbackProcessedBy.
  ///
  /// In en, this message translates to:
  /// **'Processed by {name} at {time}'**
  String feedbackProcessedBy(String name, String time);

  /// Label for feedbackPurpose
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get feedbackPurpose;

  /// Label for feedbackRequired
  ///
  /// In en, this message translates to:
  /// **'Purpose and content are required.'**
  String get feedbackRequired;

  /// No description provided for @feedbackSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send feedback: {error}'**
  String feedbackSendFailed(String error);

  /// Label for feedbackSent
  ///
  /// In en, this message translates to:
  /// **'Feedback sent successfully.'**
  String get feedbackSent;

  /// Label for statusCompleted
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// Label for statusInProgress
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get statusInProgress;

  /// Label for statusPending
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// Registration legal agreement required message
  ///
  /// In en, this message translates to:
  /// **'Please agree to the Privacy Policy and Terms of Service before registering.'**
  String get acceptLegalTermsRequired;

  /// Account deletion cancellation is pending
  ///
  /// In en, this message translates to:
  /// **'Cancellation is waiting for administrator confirmation.'**
  String get accountDeletionCancellationPending;

  /// Account deletion cancellation submitted
  ///
  /// In en, this message translates to:
  /// **'Cancellation requested. Waiting for administrator confirmation.'**
  String get accountDeletionCancellationSubmitted;

  /// Cancel an account deletion request
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get accountDeletionCancelRequest;

  /// Confirmation after self-service account deletion
  ///
  /// In en, this message translates to:
  /// **'Your deletion request was sent to an administrator.'**
  String get accountDeletionCompleted;

  /// Self-service account deletion error
  ///
  /// In en, this message translates to:
  /// **'Account deletion failed: {message}'**
  String accountDeletionFailed(Object message);

  /// Account deletion request is pending
  ///
  /// In en, this message translates to:
  /// **'Request pending'**
  String get accountDeletionPending;

  /// Pending account deletion explanation
  ///
  /// In en, this message translates to:
  /// **'Your account deletion request is waiting for administrator review. You can request cancellation if you no longer want to delete the account.'**
  String get accountDeletionPendingDescription;

  /// Account deletion request explanation
  ///
  /// In en, this message translates to:
  /// **'Your request will be sent to an administrator. The account and related data will be deleted only after approval.'**
  String get accountDeletionRequestDescription;

  /// Short account menu label for account deletion
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountMenuAccountDeletion;

  /// Account deletion request hint for administrators
  ///
  /// In en, this message translates to:
  /// **'Submit an account and data deletion request for administrator review.'**
  String get accountDeletionAdminReviewHint;

  /// Short account menu label for data export
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get accountMenuDataExport;

  /// Administrator confirmed cancellation
  ///
  /// In en, this message translates to:
  /// **'Cancellation confirmed and the original deletion request was removed.'**
  String get adminAccountDeletionCancellationConfirmed;

  /// Cancellation request shown to administrators
  ///
  /// In en, this message translates to:
  /// **'The user requested cancellation of account deletion.'**
  String get adminAccountDeletionCancellationRequested;

  /// Administrator completed account deletion
  ///
  /// In en, this message translates to:
  /// **'The account and its related data were deleted.'**
  String get adminAccountDeletionCompleted;

  /// Administrator confirms cancellation
  ///
  /// In en, this message translates to:
  /// **'Confirm cancellation'**
  String get adminAccountDeletionConfirmCancellation;

  /// Registration legal agreement prefix
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the '**
  String get agreeToLegalTermsPrefix;

  /// Confirmation after data export
  ///
  /// In en, this message translates to:
  /// **'Your data export is ready: {path}'**
  String dataExportCompleted(Object path);

  /// Data export error
  ///
  /// In en, this message translates to:
  /// **'Data export failed: {message}'**
  String dataExportFailed(Object message);

  /// Pages included in personal data export
  ///
  /// In en, this message translates to:
  /// **'Included pages: calendar, memories, accounting records, and point records.'**
  String get dataExportIncludedPages;

  /// Personal data export request explanation
  ///
  /// In en, this message translates to:
  /// **'Your personal data will be downloaded as Excel. Recommended events and attractions are excluded; the workbook lists all included data.'**
  String get dataExportRequestDescription;

  /// Personal data export summary sheet name
  ///
  /// In en, this message translates to:
  /// **'Export summary'**
  String get dataExportSummarySheet;

  /// Label for exportExcel
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportExcel;

  /// Label for exportFailed
  ///
  /// In en, this message translates to:
  /// **'❌ Export failed'**
  String get exportFailed;

  /// Label for exportInProgress
  ///
  /// In en, this message translates to:
  /// **'❌ The previous file export is still in progress.'**
  String get exportInProgress;

  /// Label for exportSuccess
  ///
  /// In en, this message translates to:
  /// **'✅ Export successful'**
  String get exportSuccess;

  /// Short status shown beside a legal document link after reading
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get legalDocumentRead;

  /// Confirmation shown when a legal document has been read
  ///
  /// In en, this message translates to:
  /// **'Reading complete'**
  String get legalDocumentReadComplete;

  /// Connector between privacy policy and terms of service
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get legalTermsConnector;

  /// Label for noEventsToExport
  ///
  /// In en, this message translates to:
  /// **'❌ No events to export'**
  String get noEventsToExport;

  /// Label for notSupportExport
  ///
  /// In en, this message translates to:
  /// **'⚠️ Not support export'**
  String get notSupportExport;

  /// Label for privacy policy
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// Message shown when both legal documents have not been read
  ///
  /// In en, this message translates to:
  /// **'Please read both the Privacy Policy and Terms of Service before agreeing.'**
  String get readLegalTermsRequired;

  /// Label for account deletion request
  ///
  /// In en, this message translates to:
  /// **'Request account deletion'**
  String get requestAccountDeletion;

  /// Label for personal data export request
  ///
  /// In en, this message translates to:
  /// **'Request personal data export'**
  String get requestDataExport;

  /// Label for terms of service
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// Record statistics and content insights: totalIncomeExpense
  ///
  /// In en, this message translates to:
  /// **'Total Net'**
  String get totalIncomeExpense;

  /// Record statistics and content insights: monthlyIncomeExpense
  ///
  /// In en, this message translates to:
  /// **'This Month’s Net'**
  String get monthlyIncomeExpense;

  /// Record statistics and content insights: monthlyPoints
  ///
  /// In en, this message translates to:
  /// **'This Month’s Points'**
  String get monthlyPoints;

  /// Record statistics and content insights: recordStatistics
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get recordStatistics;

  /// Record statistics and content insights: viewCharts
  ///
  /// In en, this message translates to:
  /// **'View charts'**
  String get viewCharts;

  /// Record statistics and content insights: cumulativeMonthly
  ///
  /// In en, this message translates to:
  /// **'Cumulative total'**
  String get cumulativeMonthly;

  /// Record statistics and content insights: monthlyNet
  ///
  /// In en, this message translates to:
  /// **'Monthly net'**
  String get monthlyNet;

  /// Record statistics and content insights: lastTwelveMonths
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get lastTwelveMonths;

  /// Label for statisticsPeriodNet
  ///
  /// In en, this message translates to:
  /// **'Net for this period'**
  String get statisticsPeriodNet;

  /// Label for statisticsAccountTotal
  ///
  /// In en, this message translates to:
  /// **'Full account total'**
  String get statisticsAccountTotal;

  /// Label for statisticsTapMonth
  ///
  /// In en, this message translates to:
  /// **'Select a month to see its value'**
  String get statisticsTapMonth;

  /// Record statistics and content insights: invalidEventDateRange
  ///
  /// In en, this message translates to:
  /// **'The end date cannot be before the start date.'**
  String get invalidEventDateRange;

  /// The calendar or memory draft has no date on this endpoint
  ///
  /// In en, this message translates to:
  /// **'No date set'**
  String get eventScheduleDateUnset;

  /// The calendar or memory draft has no time on this endpoint
  ///
  /// In en, this message translates to:
  /// **'No time set'**
  String get eventScheduleTimeUnset;

  /// End date is later than the start day
  ///
  /// In en, this message translates to:
  /// **'Across days'**
  String get eventScheduleCrossDay;

  /// Existing same-day editor rule aligned an earlier end time to the start
  ///
  /// In en, this message translates to:
  /// **'End time {time} was earlier than the start; it was aligned to the start time.'**
  String eventScheduleTimeAligned(String time);

  /// Record statistics and content insights: activityPerformance
  ///
  /// In en, this message translates to:
  /// **'Activity Insights'**
  String get activityPerformance;

  /// Record statistics and content insights: attractionPerformance
  ///
  /// In en, this message translates to:
  /// **'Attraction Insights'**
  String get attractionPerformance;

  /// Record statistics and content insights: viewPerformance
  ///
  /// In en, this message translates to:
  /// **'View insights'**
  String get viewPerformance;

  /// Tooltip clarifying that activity insights cover only content created by the signed-in user.
  ///
  /// In en, this message translates to:
  /// **'Insights for activities you created'**
  String get personalActivityPerformanceHint;

  /// Page title for insights about activities created by the signed-in user.
  ///
  /// In en, this message translates to:
  /// **'My Activity Insights'**
  String get personalActivityPerformanceTitle;

  /// Tooltip clarifying that attraction insights cover only content created by the signed-in user.
  ///
  /// In en, this message translates to:
  /// **'Insights for attractions you created'**
  String get personalAttractionPerformanceHint;

  /// Page title for insights about attractions created by the signed-in user.
  ///
  /// In en, this message translates to:
  /// **'My Attraction Insights'**
  String get personalAttractionPerformanceTitle;

  /// Content performance filters and layout
  ///
  /// In en, this message translates to:
  /// **'Not expired'**
  String get performanceActive;

  /// Content performance filters and layout
  ///
  /// In en, this message translates to:
  /// **'Expiry month'**
  String get performanceExpiryMonth;

  /// Content performance filters and layout
  ///
  /// In en, this message translates to:
  /// **'Engagement overview'**
  String get performanceOverview;

  /// Content performance filters and layout
  ///
  /// In en, this message translates to:
  /// **'Content details'**
  String get performanceContents;

  /// Content performance filters and layout
  ///
  /// In en, this message translates to:
  /// **'Select a month to show content expiring that month. Unexpired shows all unexpired content and clears the month. Metrics are lifetime totals.'**
  String get performancePeriodHint;

  /// Content performance filters and layout
  ///
  /// In en, this message translates to:
  /// **'No expiry date'**
  String get performanceNoExpiry;

  /// Search own content by title or city, combined with expiry month
  ///
  /// In en, this message translates to:
  /// **'Name or city'**
  String get performanceSearchHint;

  /// Content with all six counters zero is hidden
  ///
  /// In en, this message translates to:
  /// **'Content without statistics is not shown.'**
  String get performanceHideZeroHint;

  /// Performance query timeout with retry guidance
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Retry or narrow your search.'**
  String get performanceTimeout;

  /// Empty state for content performance and record statistics
  ///
  /// In en, this message translates to:
  /// **'No data to display'**
  String get statisticsNoData;

  /// Numerator is this content's metric; denominator is the same metric summed across the current filtered results
  ///
  /// In en, this message translates to:
  /// **'Share: this item / filtered total'**
  String get performanceMetricShareHint;

  /// Short tooltip for a metric ratio in a performance detail card
  ///
  /// In en, this message translates to:
  /// **'{metric}: this item / filtered total'**
  String performanceMetricShareLabel(String metric);

  /// Tooltip explaining the filtered metric share and why it is not a unique visitor count
  ///
  /// In en, this message translates to:
  /// **'The numerator is this item\'s value; the denominator is the same metric\'s total for the current month filter and search. For example, 25/100 means 25%. These figures are not unique visitor counts.'**
  String get performanceMetricShareExplanation;

  /// Label for recommendationReport
  ///
  /// In en, this message translates to:
  /// **'Report content'**
  String get recommendationReport;

  /// Label for recommendationReportCopyright
  ///
  /// In en, this message translates to:
  /// **'Copyright infringement'**
  String get recommendationReportCopyright;

  /// Label for recommendationReportInappropriate
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get recommendationReportInappropriate;

  /// Label for recommendationBlockAuthor
  ///
  /// In en, this message translates to:
  /// **'Block author'**
  String get recommendationBlockAuthor;

  /// Label for recommendationBlockExplanation
  ///
  /// In en, this message translates to:
  /// **'Hide recommendations from this author. You can undo this in Account Security.'**
  String get recommendationBlockExplanation;

  /// Label for recommendationReportExplanation
  ///
  /// In en, this message translates to:
  /// **'Reporting temporarily unpublishes this item until an administrator reviews it.'**
  String get recommendationReportExplanation;

  /// Label for recommendationModerationFailed
  ///
  /// In en, this message translates to:
  /// **'Could not complete the moderation action. Try again.'**
  String get recommendationModerationFailed;

  /// Label for recommendationAuthorBlocked
  ///
  /// In en, this message translates to:
  /// **'Author blocked.'**
  String get recommendationAuthorBlocked;

  /// Label for recommendationReportSent
  ///
  /// In en, this message translates to:
  /// **'Report sent. The item is hidden pending review.'**
  String get recommendationReportSent;

  /// Label for recommendationReports
  ///
  /// In en, this message translates to:
  /// **'Content reports'**
  String get recommendationReports;

  /// Label for recommendationBlockedAuthors
  ///
  /// In en, this message translates to:
  /// **'Blocked authors'**
  String get recommendationBlockedAuthors;

  /// Rights reminder on the event and place submission form
  ///
  /// In en, this message translates to:
  /// **'Only submit text, covers and sub-event materials you created or have permission to share publicly. Credit or a source link does not replace permission. Review checks whether your submission is complete; it does not verify permission.'**
  String get recommendationSubmissionRightsReminder;

  /// Author action or status for an unpublished recommendation
  ///
  /// In en, this message translates to:
  /// **'Make unpublished'**
  String get recommendationAuthorUnpublish;

  /// Author action or status for an unpublished recommendation
  ///
  /// In en, this message translates to:
  /// **'This removes the submission from public recommendations without deleting it. An administrator must review it again before it can go public.'**
  String get recommendationAuthorUnpublishHint;

  /// Author action or status for an unpublished recommendation
  ///
  /// In en, this message translates to:
  /// **'Submission is now unpublished.'**
  String get recommendationAuthorUnpublished;

  /// Author action or status for an unpublished recommendation
  ///
  /// In en, this message translates to:
  /// **'Could not make the submission unpublished. Please try again.'**
  String get recommendationAuthorUnpublishFailed;

  /// Author action or status for an unpublished recommendation
  ///
  /// In en, this message translates to:
  /// **'This submission is not visible to the public.'**
  String get recommendationPrivateSubmissionHint;

  /// Label for recommendationDismissReport
  ///
  /// In en, this message translates to:
  /// **'Dismiss report'**
  String get recommendationDismissReport;

  /// Label for recommendationUnblock
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get recommendationUnblock;

  /// Label for recommendationReusePermission
  ///
  /// In en, this message translates to:
  /// **'Reuse permission'**
  String get recommendationReusePermission;

  /// Label for recommendationReuseHelp
  ///
  /// In en, this message translates to:
  /// **'Record the rights basis and credit before making imported content public. Content approval is a separate step.'**
  String get recommendationReuseHelp;

  /// Label for recommendationReuseEvidence
  ///
  /// In en, this message translates to:
  /// **'Source and permission or facts-only basis'**
  String get recommendationReuseEvidence;

  /// Label for recommendationReuseCredit
  ///
  /// In en, this message translates to:
  /// **'Credit shown to readers'**
  String get recommendationReuseCredit;

  /// Publication is blocked until reuse permission is confirmed
  ///
  /// In en, this message translates to:
  /// **'Confirm the permission to reuse this content before publishing.'**
  String get recommendationReuseApprovalRequired;

  /// Label for recommendationReuseRequired
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get recommendationReuseRequired;

  /// Label for recommendationRevokeReuse
  ///
  /// In en, this message translates to:
  /// **'Revoke reuse permission'**
  String get recommendationRevokeReuse;

  /// Label for recommendationPostingSuspended
  ///
  /// In en, this message translates to:
  /// **'Posting is temporarily unavailable. Please contact an administrator.'**
  String get recommendationPostingSuspended;

  /// Label for recommendationPostingSuspensions
  ///
  /// In en, this message translates to:
  /// **'Posting suspensions'**
  String get recommendationPostingSuspensions;

  /// Label for recommendationSuspendPosting
  ///
  /// In en, this message translates to:
  /// **'Suspend posting'**
  String get recommendationSuspendPosting;

  /// Label for recommendationRestorePosting
  ///
  /// In en, this message translates to:
  /// **'Restore posting'**
  String get recommendationRestorePosting;

  /// Label for recommendationKeepUnpublished
  ///
  /// In en, this message translates to:
  /// **'Keep unpublished'**
  String get recommendationKeepUnpublished;

  /// Label for recommendationRepublish
  ///
  /// In en, this message translates to:
  /// **'Republish'**
  String get recommendationRepublish;

  /// Label for recommendationManualReviewExplanation
  ///
  /// In en, this message translates to:
  /// **'Before switching to standard review, clear the description, cover, and sub-events. Keep only basic facts and the original link. The saved item remains unpublished. To retain material, keep reuse review.'**
  String get recommendationManualReviewExplanation;

  /// A sourced submission with materials cannot switch to standard review
  ///
  /// In en, this message translates to:
  /// **'Clear the description, cover, and sub-events before switching, or keep reuse review.'**
  String get recommendationManualReviewCleanDraftRequired;

  /// Label for recommendationKeepReuseReview
  ///
  /// In en, this message translates to:
  /// **'Keep reuse review'**
  String get recommendationKeepReuseReview;

  /// Label for recommendationManualReview
  ///
  /// In en, this message translates to:
  /// **'Use standard review'**
  String get recommendationManualReview;

  /// Label for puzzleMapCredits
  ///
  /// In en, this message translates to:
  /// **'Map credits and license'**
  String get puzzleMapCredits;

  /// Label for puzzleMapChanges
  ///
  /// In en, this message translates to:
  /// **'Life Pilot converted the original to PNG, added attribution and divides the image into puzzle pieces. The adaptation uses the same license.'**
  String get puzzleMapChanges;

  /// Label for puzzleMapOriginal
  ///
  /// In en, this message translates to:
  /// **'View original on Wikimedia Commons'**
  String get puzzleMapOriginal;

  /// Label for puzzleMapDownload
  ///
  /// In en, this message translates to:
  /// **'Download adapted PNG'**
  String get puzzleMapDownload;

  /// Label for puzzleMapDownloadFailed
  ///
  /// In en, this message translates to:
  /// **'Could not export the map.'**
  String get puzzleMapDownloadFailed;

  /// Label for recommendationAlreadyReported
  ///
  /// In en, this message translates to:
  /// **'You have already reported this submission.'**
  String get recommendationAlreadyReported;

  /// Loads the next page of pending content reports
  ///
  /// In en, this message translates to:
  /// **'Load more reports'**
  String get recommendationReviewLoadMore;

  /// Shown when the content changed since the moderator opened the report
  ///
  /// In en, this message translates to:
  /// **'The content has changed. The report is still pending. Review the latest version before confirming publication.'**
  String get recommendationReviewVersionChanged;

  /// Moderator checklist guidance
  ///
  /// In en, this message translates to:
  /// **'Check that the body, cover and sub-event information is complete. This review does not certify rights. Any required reuse permission must already be documented before publication.'**
  String get recommendationMaterialsReviewHint;

  /// recommendationReviewSource
  ///
  /// In en, this message translates to:
  /// **'Source: {value}'**
  String recommendationReviewSource(String value);

  /// recommendationReviewNoImportSource
  ///
  /// In en, this message translates to:
  /// **'Not marked as imported'**
  String get recommendationReviewNoImportSource;

  /// recommendationReviewCredit
  ///
  /// In en, this message translates to:
  /// **'Public credit: {value}'**
  String recommendationReviewCredit(String value);

  /// recommendationReviewCreditMissing
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get recommendationReviewCreditMissing;

  /// recommendationReviewSourceHint
  ///
  /// In en, this message translates to:
  /// **'Before publishing, check the source and credit. Credit does not replace permission.'**
  String get recommendationReviewSourceHint;

  /// recommendationReviewSourceUnavailable
  ///
  /// In en, this message translates to:
  /// **'Source and credit are not available for this review.'**
  String get recommendationReviewSourceUnavailable;

  /// recommendationReviewAcquisition
  ///
  /// In en, this message translates to:
  /// **'Acquisition status: {value}'**
  String recommendationReviewAcquisition(String value);

  /// recommendationReviewAcquisitionVerified
  ///
  /// In en, this message translates to:
  /// **'Approved for acquisition, not for public reuse'**
  String get recommendationReviewAcquisitionVerified;

  /// recommendationReviewAcquisitionProvisional
  ///
  /// In en, this message translates to:
  /// **'Provisional: acquisition and staging permission unverified'**
  String get recommendationReviewAcquisitionProvisional;

  /// recommendationReviewAcquisitionNotAllowed
  ///
  /// In en, this message translates to:
  /// **'Not currently approved for acquisition or disabled'**
  String get recommendationReviewAcquisitionNotAllowed;

  /// recommendationReviewAcquisitionUnknown
  ///
  /// In en, this message translates to:
  /// **'Status unavailable'**
  String get recommendationReviewAcquisitionUnknown;

  /// eventRefreshSourceResults
  ///
  /// In en, this message translates to:
  /// **'Source refresh results'**
  String get eventRefreshSourceResults;

  /// eventRefreshSourceResultsHint
  ///
  /// In en, this message translates to:
  /// **'Shows sources attempted in this run. Read counts are parsed events; unconfirmed rows may already have been saved.'**
  String get eventRefreshSourceResultsHint;

  /// eventRefreshSourceReadFailed
  ///
  /// In en, this message translates to:
  /// **'Read failed'**
  String get eventRefreshSourceReadFailed;

  /// eventRefreshSourceWriteUnconfirmed
  ///
  /// In en, this message translates to:
  /// **'Processing incomplete'**
  String get eventRefreshSourceWriteUnconfirmed;

  /// eventRefreshSourceEmpty
  ///
  /// In en, this message translates to:
  /// **'No events to import'**
  String get eventRefreshSourceEmpty;

  /// eventRefreshSourceSucceeded
  ///
  /// In en, this message translates to:
  /// **'Read complete'**
  String get eventRefreshSourceSucceeded;

  /// eventRefreshSourceFetched
  ///
  /// In en, this message translates to:
  /// **'Read: {value}'**
  String eventRefreshSourceFetched(String value);

  /// eventRefreshSourceInserted
  ///
  /// In en, this message translates to:
  /// **'Added: {value}'**
  String eventRefreshSourceInserted(String value);

  /// eventRefreshSourceDuplicates
  ///
  /// In en, this message translates to:
  /// **'Duplicates: {value}'**
  String eventRefreshSourceDuplicates(String value);

  /// eventRefreshSourceRejected
  ///
  /// In en, this message translates to:
  /// **'Skipped: {value}'**
  String eventRefreshSourceRejected(String value);

  /// eventRefreshSourceFailedCount
  ///
  /// In en, this message translates to:
  /// **'Failed or unconfirmed: {value}'**
  String eventRefreshSourceFailedCount(String value);

  /// Moderator checkbox for the main text
  ///
  /// In en, this message translates to:
  /// **'Main text checked'**
  String get recommendationReviewBody;

  /// Moderator checkbox for the cover
  ///
  /// In en, this message translates to:
  /// **'Cover checked'**
  String get recommendationReviewCover;

  /// Moderator checkbox for sub-event text and images
  ///
  /// In en, this message translates to:
  /// **'Sub-event text and images checked'**
  String get recommendationReviewSubEvents;

  /// Explanation that external cover images are not embedded
  ///
  /// In en, this message translates to:
  /// **'External covers are not embedded. Use the original site link when available.'**
  String get recommendationExternalCoverLinkOnly;

  /// Public copyright notice and counter-notice contact
  ///
  /// In en, this message translates to:
  /// **'Copyright notices and counter-notices'**
  String get copyrightContact;

  /// Device appearance option in the account menu
  ///
  /// In en, this message translates to:
  /// **'Dark notebook mode'**
  String get darkNotebookMode;

  /// Empty state when recommendation filters have no matches
  ///
  /// In en, this message translates to:
  /// **'No recommendations match these filters.'**
  String get recommendationNoMatches;

  /// Toggle saved or favorited recommendation
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get recommendationFavorite;

  /// Open the existing source website from recommendation details
  ///
  /// In en, this message translates to:
  /// **'Open original site'**
  String get recommendationOpenSource;

  /// Ledger detail filters and results
  ///
  /// In en, this message translates to:
  /// **'Current filters'**
  String get ledgerCurrentFilters;

  /// Schedule label on the ledger detail source card
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get ledgerSourceSchedule;

  /// The source card explains that the account list is not filtered to the originating event
  ///
  /// In en, this message translates to:
  /// **'All account entries'**
  String get ledgerAllAccountEntries;

  /// The account entry list uses the current filters, not the originating event
  ///
  /// In en, this message translates to:
  /// **'Account entries · Current filters'**
  String get ledgerAccountFilteredEntries;

  /// Ledger detail filters and results
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get ledgerAllDates;

  /// Ledger detail filters and results
  ///
  /// In en, this message translates to:
  /// **'Filter by date'**
  String get ledgerFilterDates;

  /// Clear only the date range draft in ledger filters
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get ledgerClearDates;

  /// Apply the date range in ledger filters
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get ledgerApplyDates;

  /// Load the next page of ledger accounts or records
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get ledgerLoadMore;

  /// Next page of ledger accounts or records could not be loaded
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the next page'**
  String get ledgerNextPageFailed;

  /// Ledger detail filters and results
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get ledgerClearFilters;

  /// Ledger detail filters and results
  ///
  /// In en, this message translates to:
  /// **'No records yet'**
  String get ledgerNoRecords;

  /// Ledger detail filters and results
  ///
  /// In en, this message translates to:
  /// **'No records match these filters'**
  String get ledgerNoFilterMatches;

  /// Ledger entry currency picker
  ///
  /// In en, this message translates to:
  /// **'Entry currency'**
  String get ledgerEntryCurrency;

  /// Ledger entry currency picker
  ///
  /// In en, this message translates to:
  /// **'Account main currency'**
  String get ledgerAccountMainCurrency;

  /// Ledger entry currency picker
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get ledgerMainCurrencyUnavailable;

  /// Label for the proposed main currency in the account currency picker
  ///
  /// In en, this message translates to:
  /// **'New main currency'**
  String get ledgerNewMainCurrency;

  /// Ledger entry currency picker
  ///
  /// In en, this message translates to:
  /// **'Search currency code'**
  String get ledgerCurrencyCodeSearch;

  /// Ledger entry currency picker
  ///
  /// In en, this message translates to:
  /// **'No matching currency'**
  String get ledgerCurrencyNoMatches;

  /// Set only the draft ledger entry date to today, keeping its time
  ///
  /// In en, this message translates to:
  /// **'Back to today'**
  String get ledgerRecordBackToToday;

  /// Discards a shared ledger proposal before submission
  ///
  /// In en, this message translates to:
  /// **'Discard unsent proposal'**
  String get ledgerDiscardUnsentProposal;

  /// Inline validation for the accounting amount field
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero.'**
  String get ledgerAmountInvalid;

  /// Inline validation for the whole-number points field
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number greater than zero.'**
  String get ledgerPointsInvalid;

  /// Inline validation for the points proposal's direction-specific limit
  ///
  /// In en, this message translates to:
  /// **'This value exceeds the proposal limit.'**
  String get ledgerPointsProposalLimit;

  /// Title for the entire ledger account deletion confirmation
  ///
  /// In en, this message translates to:
  /// **'Delete the entire account?'**
  String get ledgerDeleteEntireAccount;

  /// Primary safe action in the ledger account deletion confirmation
  ///
  /// In en, this message translates to:
  /// **'Keep account'**
  String get ledgerKeepAccount;

  /// Sharing status for a local-only ledger account
  ///
  /// In en, this message translates to:
  /// **'This device only · Not shared'**
  String get ledgerAccountDeviceOnly;

  /// Explains that removing a ledger account disables it without erasing its entries
  ///
  /// In en, this message translates to:
  /// **'The account will be disabled and removed from the overview. Its existing entries will not be erased.'**
  String get ledgerDeleteAccountImpact;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ja', 'ko', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'ja': return AppLocalizationsJa();
    case 'ko': return AppLocalizationsKo();
    case 'zh': return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
