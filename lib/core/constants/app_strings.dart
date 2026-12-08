import 'package:flutter/foundation.dart';

/// **All user-facing copy, grouped by screen.**
///
/// Screens reference these constants instead of inline literals so:
/// * wording stays consistent (especially the trust language),
/// * the strings test can guard the rules (`test/decisions_test.dart`),
/// * a future localization pass has one file to translate.
///
/// There is no logic here — only text. Dynamic values (counts, dates) are
/// composed at the call site; short affixes such as [CommonStrings.leadsSuffix]
/// exist so the noun stays identical everywhere.
///
/// **Trust rule:** the app never claims our contact data is verified. The only
/// approved use of "verify" is [ProStrings.aiVerifyFeature], a future Pro
/// capability always shown with a "Coming soon" badge.
abstract final class AppStrings {
  // Product identity.
  static const String appName = 'ClientHunt';
  static const String wordmark = 'ClientHunt';
  static const String tagline = 'Find your next client';
  static const String version = '1.0.0 (1)';
  static const String madeBy = 'Made with care by Craftline Interactive';
  static const String supportEmail = 'support@yourdomain';
}

/// Copy shared by several screens.
abstract final class CommonStrings {
  // States.
  static const String loading = 'Loading';

  // Navigation.
  static const String searchTab = 'Search';
  static const String savedTab = 'Saved';
  static const String settingsTab = 'Settings';

  // Verb / action labels.
  static const String cancel = 'Cancel';
  static const String close = 'Close';
  static const String done = 'Done';
  static const String apply = 'Apply';
  static const String reset = 'Reset';
  static const String retry = 'Try again';
  static const String save = 'Save';
  static const String delete = 'Delete';
  static const String add = 'Add';
  static const String selectAll = 'Select all';
  static const String clearAll = 'Clear all';

  // Counts and nouns.
  static const String leadsSuffix = 'leads';
  static const String emailsSuffix = 'emails';
  static const String phonesSuffix = 'phones';
  static const String resultsLabel = 'Results';

  // Contact-launch outcomes, shared by Results and Lead Detail.
  static const String launchingCall = 'Opening the phone app';
  static const String launchingWhatsApp = 'Opening WhatsApp';
  static const String launchingEmail = 'Opening the email app';
  static const String contactUnavailable =
      'No app on this device can handle that.';
  static const String contactFailed = 'Could not open the app. Try again.';

  // Tooltips.
  static const String backTooltip = 'Back';
  static const String closeTooltip = 'Close';
  static const String moreTooltip = 'More options';
  static const String copyTooltip = 'Copy';
  static const String sortTooltip = 'Sort';
  static const String filtersTooltip = 'Filters';
  static const String searchTooltip = 'Search';

  // Shared failures.
  static const String noNetworkTitle = 'No connection';
  static const String noNetworkBody = 'Check your connection and try again.';
  static const String genericErrorTitle = 'Something went wrong';
  static const String genericErrorBody = 'Please try again in a moment.';

  // Placeholders.
  static const String placeholderCaption =
      'Placeholder screen — built in a later prompt.';
}

/// Copy for the rewarded and interstitial ad model.
///
/// There are no banner or native ad placements in the product. A Free search is
/// preceded by an opt-in rewarded ad, and interstitials only appear at natural
/// breaks (see the README "Ads model" section).
abstract final class AdsStrings {
  // Rewarded opt-in dialog, shown before a Free search.
  static const String rewardedTitle = 'Watch a short ad to search';
  static const String rewardedBody =
      'Free searches are supported by a short ad. Pro searches run without '
      'ads.';
  static const String rewardedWatch = 'Watch ad';
  static const String rewardedGoPro = 'Go Pro';

  // Rewarded outcomes.
  static const String rewardedDismissed =
      'Watch the full ad to run your search.';
  static const String rewardedFailed = 'The ad could not be shown. Try again.';

  // Test ad page. Debug builds only; prompt E replaces it with AdMob.
  static const String testAdLabel = 'Test ad';
  static const String testAdRewardedHeadline = 'Sample rewarded ad';
  static const String testAdInterstitialHeadline = 'Sample interstitial ad';
  static const String testAdBody =
      'This stands in for a real ad. Prompt E swaps it for AdMob with test ad '
      'unit ids first.';
  static const String testAdRewardNote =
      'The reward is earned when this countdown ends.';
  static const String testAdClose = 'Close';
  static const String testAdSecondsSuffix = 's';

  // Settings and paywall copy that describes the ad model.
  static const String noBannersNote =
      'ClientHunt shows no banner ads — only an optional ad before a free '
      'search, and occasional full-screen ads at natural breaks.';
}

/// Search tab (`/search`).
abstract final class HomeStrings {
  static const String overline = 'Find your next client';
  static const String question = 'Who are you looking for?';
  static const String nicheHint = 'Niche, e.g. Dentists';
  static const String locationHint = 'City or area, e.g. Ahmedabad';
  static const String useMyLocation = 'Use my location';
  static const String sources = 'Sources';
  static const String proSources = 'Pro sources';
  static const String quickFilters = 'Quick filters';
  static const String filtersChip = 'Filters';
  static const String findLeads = 'Find Leads';
  static const String recent = 'Recent';
  static const String clearRecentTitle = 'Clear recent searches?';
  static const String clearRecentBody =
      'This removes your search history from this device. Saved leads are not '
      'affected.';
  static const String clearRecentConfirm = 'Clear history';
  static const String quotaSuffix = 'free today';
  static const String quotaExhaustedTitle = 'Daily searches used';
  static const String quotaExhaustedBody =
      'You have used today\'s free searches. Go Pro for unlimited searches, or '
      'wait until tomorrow.';
  static const String leadsReadySuffix = 'leads found';

  // Field affordances and validation. Errors are plain text with an info icon,
  // never red: the palette has no hue.
  static const String clearNiche = 'Clear niche';
  static const String clearLocation = 'Clear city';
  static const String nicheSemantic = 'Niche';
  static const String locationSemantic = 'City or area';
  static const String tooShortHint = 'Enter at least 2 characters';
  static const String tooLongHint = 'Keep it under 60 characters';
  static const String invalidCharactersHint =
      "Use letters, numbers and . , & ' - /";

  // Location.
  static const String locationDenied =
      'Location permission is off. Type a city instead.';
  static const String locationUnavailable =
      'Could not find your location. Type a city instead.';
  static const String locating = 'Finding your city…';

  // Sources and filters.
  static const String lastSourceRequired = 'Keep at least one source selected.';
  static const String lockedSourceSemantics = 'Pro feature, locked';
  static const String filtersBadgeTooltip = 'Filters';

  // Quota.
  static const String unlimited = 'Unlimited';
  static const String quotaTooltip = 'Free searches left today';
  static const String dailyLimitReached = 'Daily limit reached';

  // Recent.
  static const String recentLeadsSuffix = 'leads';
  static const String clearRecentToast = 'Search history cleared';
  static const String metaSeparator = ' · ';

  // Top bar.
  static const String proTooltip = 'ClientHunt Pro';
  static const String proLabel = 'Pro';

  // Rewarded outcomes shown on Home.
  static const String searchReady = 'Free search available';
}

/// Results (`/results`).
abstract final class ResultsStrings {
  static const String title = 'Search results';
  static const String searchInResults = 'Search within leads';
  static const String statsLeads = 'Leads';
  static const String statsEmails = 'Emails';
  static const String statsPhones = 'Phones';

  /// Approved negation. Not a claim that anything was verified.
  static const String unverifiedNotice = 'Emails are unverified';

  static const String filterAll = 'All';
  static const String filterEmail = 'Email';
  static const String filterPhone = 'Phone';
  static const String filterWebsite = 'Website';
  static const String filterWhatsApp = 'WhatsApp';
  static const String filterRating4 = 'Rating 4+';
  static const String filterSaved = 'Saved';

  // Route hand-off from Home (placeholder until B2).
  static const String handoffTitle = 'Search request';
  static const String handoffCaption =
      'Passed from Home through the route extra. Results arrive in the next '
      'prompt.';
  static const String handoffMissing =
      'This search could not be restored. Go back and run it again.';
  static const String nicheLabel = 'Niche';
  static const String locationLabel = 'Location';
  static const String sourcesLabel = 'Sources';
  static const String filtersLabel = 'Filters';
  static const String filtersNone = 'None';

  static const String selectAll = 'Select all';
  static const String exportLeads = 'Export Leads';
  static const String exportFormatsCaption = 'CSV · Excel · PDF · VCF';
  static const String copyAllTooltip = 'Copy all contact details';
  static const String resultsFor = 'Results for';

  // Per-card copy.
  static const String noWebsiteFound = 'No website found';
  static const String noEmailFound = 'No email found';
  static const String noPhoneFound = 'No phone found';
  static const String openNow = 'Open now';
  static const String closedNow = 'Closed now';
  static const String saveLeadTooltip = 'Save lead';
  static const String removeSavedTooltip = 'Remove from saved';
  static const String callTooltip = 'Call';
  static const String whatsAppTooltip = 'WhatsApp';
  static const String emailTooltip = 'Email';
  static const String copyContactTooltip = 'Copy contact details';

  // Top bar, stats and notes.
  static const String searchingEllipsis = 'Searching...';
  static const String goPro = 'Go Pro';
  static const String partialSourcesNote = 'Some sources could not be searched';
  static const String detailsAction = 'Details';
  static const String sourceDetailsTitle = 'Sources';
  static const String sourceDetailsBody =
      'Each source is searched separately. One blocked source does not stop the '
      'others.';
  static const String filtersChangedNote =
      'Filters changed. Search again to apply.';
  static const String searchAgain = 'Search again';

  /// Shown when a completed search hit the plan's result cap.
  static String capNote(int cap, int proCap) =>
      'Showing the first $cap leads. Pro shows up to $proCap.';

  // Source states, in words (never colour).
  static const String sourcePending = 'Waiting';
  static const String sourceRunning = 'Searching';
  static const String sourceDone = 'Done';
  static const String sourceSkippedPro = 'Pro only';
  static const String sourceBlocked = 'Blocked';
  static const String sourceFailed = 'Failed';

  // Menu and actions.
  static const String sortBy = 'Sort by';
  static const String sortRelevance = 'Relevance';
  static const String sortRating = 'Rating';
  static const String sortReviews = 'Reviews';
  static const String sortNameAZ = 'Name A to Z';
  static const String sortNewest = 'Newest';
  static const String export = 'Export';
  static const String searchHint = 'Search leads';
  static const String clearSearchTooltip = 'Clear search';
  static const String closeSearchTooltip = 'Close search';
  static const String copyEmailsTooltip = 'Copy emails';
  static const String copyPhonesTooltip = 'Copy phones';
  static const String selectLeadSemantics = 'Select lead';
  static const String exportBarTooltip = 'Export these leads';

  /// "12 selected" under the select row.
  static String selectedCount(int count) => '$count selected';

  /// "Copy emails (31)" in the copy menu.
  static String copyEmails(int count) => 'Copy emails ($count)';

  /// "Copy phones (40)" in the copy menu.
  static String copyPhones(int count) => 'Copy phones ($count)';

  /// "Found 24 so far" in the progress header.
  static String foundSoFar(int count) => 'Found $count so far';

  /// "42 leads" in the top bar subtitle.
  static String leadsCount(int count) => count == 1 ? '1 lead' : '$count leads';

  // Loading stages.
  static const String loadingQuerying = 'Searching sources';
  static const String loadingParsing = 'Reading listings';
  static const String loadingEnriching = 'Looking for contact details';
  static const String loadingValidating = 'Checking formats';
  static const String loadingDeduplicating = 'Removing duplicates';
  static const String searchingMaps = 'Searching Maps';

  // Empty and error states.
  static const String emptyTitle = 'No leads found';
  static const String emptyBody =
      'Try a broader niche, a nearby city, or fewer filters.';
  static const String emptyAction = 'Edit search';
  static const String clearFilters = 'Clear filters';
  static const String localEmptyTitle = 'No leads match';
  static const String localEmptyBody =
      'Clear the search or choose another filter to see the other leads.';
  static const String rateLimitedTitle = 'Try again in a moment';
  static const String rateLimitedBody =
      'Too many searches right now. Try again in a moment.';
  static const String sourceBlockedTitle = 'A source blocked this search';
  static const String sourceBlockedBody =
      'A source blocked this search. Try again, or search without it.';
  static const String cancelledBody =
      'The search was stopped. Run it again when you are ready.';
  static const String cancelledTitle = 'Search cancelled';
  static const String resultLimitReached =
      'You reached this plan\'s result limit.';
  static const String cancelledNotice = 'Search cancelled.';

  // Outreach outcomes (shared with Lead Detail).
  static const String launchingCall = CommonStrings.launchingCall;
  static const String launchingWhatsApp = CommonStrings.launchingWhatsApp;
  static const String launchingEmail = CommonStrings.launchingEmail;
  static const String contactUnavailable = CommonStrings.contactUnavailable;
  static const String contactFailed = CommonStrings.contactFailed;
  static const String nothingToCopy = 'There is no contact detail to copy.';

  // Fallback when the route extra is missing.
  static const String missingRequestTitle = 'Search not available';
  static const String missingRequestBody =
      'This search could not be restored. Go back and run it again.';
  static const String backToSearch = 'Back to search';

  // Toasts.
  static const String savedToast = 'Lead saved';
  static const String unsavedToast = 'Lead removed from saved';
  static const String copiedToast = 'Copied';
  static const String copiedEmailsToast = 'Emails copied';
  static const String copiedPhonesToast = 'Phones copied';
  static const String limitReachedToast = 'Saved-lead limit reached';
  static const String sourceBlockedToast = 'One source could not be searched';
}

/// Lead detail (`/lead/:id`).
abstract final class LeadDetailStrings {
  static const String title = 'Lead details';
  static const String saveToContacts = 'Save to contacts';
  static const String contactDetailsHeader = 'Contact details';

  /// Replaces the mockup's "Direct & Verified".
  static const String publicContactDetails = 'Public contact details';

  /// Approved negation, kept verbatim from the mockup.
  static const String notVerifiedNote = 'Found on a public page, not verified.';

  static const String phoneLabel = 'Phone';
  static const String secondNumberSuffix = 'second number';
  static const String emailLabel = 'Email';
  static const String websiteLabel = 'Website';
  static const String addressLabel = 'Address';

  static const String profiles = 'Profiles';
  static const String profilesCheckedSuffix = 'checked';
  static const String notFound = 'Not found';
  static const String profilesLockedHint =
      'Social profiles are included with Pro.';

  static const String businessDetails = 'Business details';
  static const String openNow = 'Open now';
  static const String changeDate = 'Change date';
  static const String factRating = 'Rating';
  static const String factReviews = 'Reviews';
  static const String factHours = 'Hours';
  static const String factStatus = 'Status';
  static const String reviewsSuffix = 'reviews';

  static const String myNotes = 'My notes';
  static const String onlyOnDevice = 'Only on this device';
  static const String addTag = 'Add tag';
  static const String noteHint = 'Add a note about this lead...';
  static const String leadStatus = 'Lead status';

  /// A date, and since C2 a local reminder at that time.
  static const String followUpDate = 'Follow-up date';
  static const String remindMe = 'Remind me';
  static const String followUpNotSet = 'Not set';
  static const String followUpClear = 'Clear';

  /// Value shown once a reminder is scheduled.
  ///
  /// "around", never an exact time: reminders are scheduled inexactly and the
  /// system may deliver them up to about an hour late.
  static String reminderAround(String when) => 'Reminder around $when';

  /// Helper line in the date picker, so the user knows when to expect the
  /// reminder.
  static const String reminderTimingHint =
      "You'll get a reminder around this time.";

  /// Muted line under the row when notifications are denied.
  static const String remindersOff =
      'Reminders are off. Turn on notifications in Settings to get alerts.';

  /// The button that opens the system notification settings.
  static const String notificationSettingsAction = 'Notification settings';

  /// Shown when the chosen time has already passed, so no reminder is set.
  static const String reminderInPast = 'That time has already passed.';

  // Tag sheet.
  static const String addTagTitle = 'Add a tag';
  static const String addTagHint = 'e.g. Hot lead';
  static const String addTagSuggestions = 'Your tags';
  static const String addTagAction = 'Add';
  static const String tagErrorEmpty = 'Type a tag first.';
  static const String tagErrorTooLong = 'Tags are up to 24 characters.';
  static const String tagErrorInvalid =
      'Use letters, numbers, spaces, - _ or & only.';
  static const String tagErrorDuplicate = 'This lead already has that tag.';
  static const String tagErrorLimit = 'A lead can have up to 10 tags.';
  static const String tagRemoveTooltip = 'Remove tag';

  // Profiles.
  static const String profileFound = 'Found';
  static const String openLinkTooltip = 'Open link';

  /// Announced on a Free user's locked profile row.
  static const String lockedProLabel = 'Pro feature, locked';

  // Contact details.
  static const String noContactDetails = 'No public contact details found';
  static const String foundOnPrefix = 'Found on';
  static const String copyAllDetails = 'Copy all details';
  static const String removeLead = 'Remove lead';

  // Actions and tooltips.
  static const String callTooltip = 'Call';
  static const String whatsAppTooltip = 'WhatsApp';
  static const String emailTooltip = 'Email';
  static const String directionsTooltip = 'Directions';
  static const String shareTooltip = 'Share';
  static const String bookmarkTooltip = 'Save lead';
  static const String unsaveTooltip = 'Remove from saved';
  static const String openWebsiteTooltip = 'Open website';
  static const String copyValueTooltip = 'Copy';

  // Confirmations.
  static const String removeTitle = 'Remove this lead?';
  static const String removeBody =
      'The lead and your notes are removed from this device. This cannot be '
      'undone.';
  static const String removeConfirm = 'Remove';

  /// Shown when unsaving would delete notes, tags, status or a follow-up date.
  static const String unsaveTitle = 'Remove this saved lead?';
  static const String unsaveBody =
      'Removing this lead also deletes your notes and tags.';
  static const String unsaveConfirm = 'Remove';

  // Toasts.
  static const String allDetailsCopied = 'All details copied';
  static const String copiedToast = 'Copied';
  static const String savedToast = 'Lead saved';
  static const String unsavedToast = 'Lead unsaved';
  static const String removedToast = 'Lead removed';
  static const String statusUpdatedToast = 'Status updated';
  static const String noteSavedToast = 'Note saved';
  static const String followUpSetToast = 'Follow-up date set';
  static const String followUpClearedToast = 'Follow-up date cleared';
  static const String saveFailedToast =
      'Could not save your change. Try again.';
  static const String shareFailedToast = 'Could not open the share sheet.';

  // States.
  static const String notFoundTitle = 'This lead is no longer available';
  static const String notFoundBody =
      'It was removed from this device. Saved leads and new searches can be '
      'opened again.';
  static const String notFoundAction = 'Go back';

  // Save to contacts / directions results.
  static const String saveContactToast = 'Saved to contacts';
  static const String directionsToast = 'Opening directions';
}

/// Saved leads (`/saved`).
abstract final class SavedStrings {
  static const String title = 'Saved leads';
  static const String allChip = 'All';
  static const String newList = 'New list';
  static const String newListTitle = 'Name this list';
  static const String newListHint = 'e.g. Ahmedabad clinics';
  static const String sortRecent = 'Recent';
  static const String viewToggleTooltip = 'Switch view';
  static const String savedAtPrefix = 'Saved';
  static const String agoSuffix = 'ago';
  static const String tomorrow = 'Tomorrow';
  static const String addToListTitle = 'Add to list';
  static const String addToListEmpty = 'No lists yet. Create one first.';
  static const String createListAction = 'Create list';

  // Lists: chip menu, sheet and limit.
  static const String listRename = 'Rename';
  static const String listDelete = 'Delete list';
  static const String renameListTitle = 'Rename this list';
  static const String saveAction = 'Save';
  static const String cancelAction = 'Cancel';
  static const String listNameEmpty = 'Give the list a name.';
  static const String listNameTooLong = 'Use 30 characters or fewer.';
  static const String listNameInvalid =
      'Use letters, numbers, spaces and - _ & . only.';
  static const String listNameDuplicate =
      'You already have a list with this name.';
  static const String listLimitReached =
      'Free accounts can have 3 lists. Go Pro for unlimited lists.';
  static String listCreated(String name) => 'Created "$name"';
  static String listRenamed(String name) => 'Renamed to "$name"';
  static const String listDeletedToast = 'List deleted. Its leads stay saved.';

  // Header, search and menu.
  static const String searchHint = 'Search saved leads';
  static const String searchTooltip = 'Search saved leads';
  static const String closeSearchTooltip = 'Close search';
  static const String clearSearchTooltip = 'Clear search';
  static const String moreTooltip = 'More options';
  static const String selectAll = 'Select all';
  static const String clearFilters = 'Clear filters';
  static const String exportVisible = 'Export visible leads';

  // Sort.
  static const String sortTooltip = 'Sort saved leads';
  static const String sortRecentlySaved = 'Recently saved';
  static String overdue(String date) => 'Overdue · $date';
  static const String sortName = 'Name A-Z';
  static const String sortFollowUp = 'Follow-up soonest';
  static const String sortStatus = 'Status';
  static const String sortRating = 'Rating';

  // Filter sheet.
  static const String filterTooltip = 'Filter saved leads';
  static const String filterTitle = 'Filter saved leads';
  static const String filterTags = 'Tags';
  static const String filterTagsHint = 'A lead matches any tag you pick.';
  static const String filterTagsEmpty = 'No tags yet.';
  static const String filterFollowUp = 'Follow-up';
  static const String followUpAny = 'Any';
  static const String followUpHas = 'Has follow-up';
  static const String followUpOverdue = 'Overdue';
  static const String resetAction = 'Reset';
  static const String applyAction = 'Apply';

  // Density.
  static const String densityComfortable = 'Comfortable cards';
  static const String densityCompact = 'Compact cards';

  // Bulk tag sheet.
  static const String tagSheetTitle = 'Tag leads';
  static const String tagModeAdd = 'Add';
  static const String tagModeRemove = 'Remove';
  static const String tagHint = 'Type a tag';
  static const String tagSuggestions = 'Your tags';
  static const String removeFromListAction = 'Remove from this list';

  // Store failure. Shown when the database cannot be opened.
  static const String storeFailedTitle =
      'We couldn\u2019t open your saved data.';
  static const String storeFailedBody =
      'Your saved leads are kept on this device. Try again, or reset the saved '
      'data if the problem continues.';
  static const String tryAgainAction = 'Try again';
  static const String resetSavedAction = 'Reset saved data';
  static const String resetSavedTitle = 'Reset saved data?';
  static const String resetSavedBody =
      'This deletes every saved lead, note, tag, list and recent search on this '
      'device, then starts with an empty store. It can\u2019t be undone.';

  // Empty states.
  static const String emptyTitle = 'Nothing saved yet';
  static const String emptyBody =
      'Save leads from your results to build your pipeline';
  static const String emptyAction = 'Start a search';
  static const String noResultsTitle = 'No leads match';
  static const String noResultsBody =
      'No saved lead matches this list, status, tag, follow-up or search.';
  static const String listEmptyTitle = 'This list is empty';
  static const String listEmptyBody =
      'Select saved leads and add them to this list from the selection bar.';

  // Limit. Free only; the wording is fixed by the B4 brief.
  static String nearLimit(int count, int cap) =>
      '$count of $cap saved leads used';
  static const String buyPro = 'Go Pro';
  static String atLimit(int cap) =>
      'Free plan limit reached ($cap saved leads). Remove leads or go Pro to '
      'save more.';
  static String overLimit(int cap) =>
      'You have more saved leads than the Free plan allows. They are all kept, '
      'but you can\'t save new ones until you are under $cap or go Pro.';

  // Selection and deletion.
  static const String selectedSuffix = 'selected';
  static const String deleteTitle = 'Delete selected leads?';
  static String deleteLeadsTitle(int count) =>
      count == 1 ? 'Delete 1 lead?' : 'Delete $count leads?';
  static String deleteLeadsBody(int count) =>
      'Their notes and tags are deleted too. This can\'t be undone.';
  static String deleteListTitle(String name) => 'Delete "$name"?';
  static String deleteListBody(int count) => count == 1
      ? 'Its 1 lead stays saved. Only the list is deleted.'
      : 'Its $count leads stay saved. Only the list is deleted.';
  static const String deletedToast = 'Leads deleted';
  static const String tagsUpdatedToast = 'Tags updated';
  static const String addedToListToast = 'Added to list';
  static const String bulkFailed = 'That did not save. Try again.';
  static const String exportSelectedTooltip = 'Export selected';
  static const String addToListTooltip = 'Add to list';
  static const String tagTooltip = 'Tag leads';
  static const String deleteTooltip = 'Delete leads';

  // Contact actions on a card.
  static const String markContactedQuestion = 'Mark as contacted?';
  static const String markAction = 'Mark';
  static const String markedContacted = 'Marked as contacted';

  // Counts that carry numbers.
  static String bulkAdded(int changed, String list) =>
      changed == 1 ? '1 lead added to $list' : '$changed leads added to $list';
  static String bulkRemoved(int changed, String list) => changed == 1
      ? '1 lead removed from $list'
      : '$changed leads removed from $list';
  static String bulkSkipped(int skipped) =>
      skipped == 1 ? '1 skipped' : '$skipped skipped';
  static String bulkTagged(int changed) =>
      changed == 1 ? 'Tagged 1 lead' : 'Tagged $changed leads';
  static String bulkUntagged(int changed) => changed == 1
      ? 'Removed a tag from 1 lead'
      : 'Removed a tag from $changed leads';
  static String confirmation(int changed, int skipped) =>
      skipped == 0 ? '' : bulkSkipped(skipped);
}

/// Filters (`/filters`).
abstract final class FiltersStrings {
  static const String title = 'Filters';
  static const String contact = 'Contact';
  static const String hasEmail = 'Has email';
  static const String hasPhone = 'Has phone';
  static const String hasWebsite = 'Has website';
  static const String hasWhatsApp = 'Has WhatsApp number';
  static const String hasSocial = 'Has social profile link';
  static const String noWebsite = 'No website';
  static const String noWebsiteHint = 'Businesses without a website';

  static const String businessQuality = 'Business quality';
  static const String minimumRating = 'Minimum rating';
  static const String minimumReviews = 'Minimum reviews';
  static const String any = 'Any';
  static const String status = 'Status';

  static const String keywords = 'Keywords';
  static const String mustInclude = 'Must include';
  static const String exclude = 'Exclude';
  static const String keywordHint = 'Type keyword...';
  static const String mustIncludeSemantic = 'Must include keywords';
  static const String excludeSemantic = 'Excluded keywords';

  static const String area = 'Area';
  static const String country = 'Country';
  static const String radius = 'Radius';

  static const String results = 'Results';
  static const String searchDepth = 'Search depth';
  static const String fast = 'Fast';
  static const String fastSubtitle = 'Listing details only';
  static const String deep = 'Deep';
  static const String deepSubtitle = 'Also reads business websites for emails';
  static const String maxResults = 'Max results';
  static const String sortBy = 'Sort by';

  static const String cleanup = 'Cleanup';
  static const String removeDuplicates = 'Remove duplicates';
  static const String skipSaved = 'Skip leads I already saved';
  static const String removeInvalidPhones = 'Remove invalid phone numbers';
  static const String groupByCity = 'Group by city';

  static const String resetAction = 'Reset';
  static const String applyFilters = 'Apply filters';
  static const String activeSuffix = 'filters active';
  static const String noneActive = 'No filters active';
  static const String lockedHint = 'Included with Pro';

  /// Announced on every locked control.
  static const String lockedProLabel = 'Pro feature, locked';

  /// Flat note at the top of Business quality when the sources are not
  /// Maps-only.
  static const String mapsOnlyNote =
      'Rating, reviews and Open now only apply to Maps leads.';

  // Area.
  static const String countryCaption = 'More countries coming soon';
  static const String radiusNote = 'Used for map searches';
  static const String radiusIncrease = 'Increase radius';
  static const String radiusDecrease = 'Decrease radius';
  static String radiusValue(int km) => '$km km';

  // Keywords.
  static const String keywordEmpty = 'Type a keyword first.';
  static const String keywordTooShort = 'Use at least 2 characters.';
  static const String keywordTooLong = 'Use 30 characters or fewer.';
  static const String keywordInvalid =
      "Use letters, numbers, spaces and - & ' . only.";
  static const String keywordTooMany = 'Up to 10 keywords per list.';
  static const String keywordDuplicate =
      'That keyword is already in this list.';
  static String keywordInOther(String otherList) =>
      'That keyword is already in "$otherList".';
  static String keywordCount(int used) => '$used of 10';

  // Sort labels.
  static const String sortRelevance = 'Relevance';
  static const String sortRating = 'Rating';
  static const String sortReviews = 'Reviews';
  static const String sortNameAZ = 'Name A to Z';

  // Apply bar.
  static const String oneActive = '1 filter active';
  static String activeCount(int count) => '$count filters active';

  // Discard.
  static const String discardTitle = 'Discard changes?';
  static const String discardBody = "Your filter changes won't be applied.";
  static const String keepEditing = 'Keep editing';
  static const String discardAction = 'Discard';

  // Summary labels (used by FilterRules.filterSummaryLabels).
  static const String noEmailLabel = 'No email required';
  static const String noPhoneLabel = 'No phone required';
  static const String openNow = 'Open now';
  static String ratingLabel(double rating) => '$rating+ rating';
  static String reviewsLabel(int reviews) => '$reviews+ reviews';
  static String includeLabel(String keyword) => 'Must include: $keyword';
  static String excludeLabel(String keyword) => 'Exclude: $keyword';
  static String maxResultsLabel(int count) => '$count results';
  static const String noDuplicatesLabel = 'Keep duplicates';
  static const String includeSavedLabel = 'Include saved leads';
  static const String keepInvalidPhonesLabel = 'Keep invalid phones';
  static String radiusLabel(int km) => '$km km radius';
}

/// Export (`/export`).
abstract final class ExportStrings {
  static const String title = 'Export leads';
  static const String whatToExport = 'What to export';
  static const String format = 'Format';
  static const String columns = 'Columns';
  static const String selectAll = 'Select all';
  static const String fileName = 'File name';
  static const String fileNameHint = 'Use letters, numbers and dashes.';
  static const String cleanup = 'Cleanup & formatting';
  static const String removeDuplicates = 'Remove duplicates';
  static const String skipNoContact = 'Skip leads without contact info';
  static const String headerRow = 'Add header row';
  static const String headerRowHint = 'CSV and Excel only';
  static const String quickCopy = 'Quick copy';
  static const String copyEmails = 'Copy emails';
  static const String copyPhones = 'Copy phones';
  static const String copyCaption = 'Copies one per line, ready to paste.';
  static const String summarySeparator = ' · ';
  static const String shareTooltip = 'Share file';
  static const String shareAction = 'Share';
  static const String exportPrefix = 'Export as';
  static const String emptyTitle = 'Nothing to export';
  static const String emptyBody = 'Save or find some leads first.';
  static const String emptyAction = 'Find leads';
  static const String copiedToast = 'Copied';
  static const String nothingToCopy = 'There is no contact detail to copy.';
  static const String exportFailedTitle = 'Export failed';
  static const String exportFailedBody = 'The file could not be written.';
  static const String shareUnavailable =
      'Sharing is not available on this device.';
  static const String shareFailed = 'Could not open the share sheet.';
  static const String selectedOnlyDisabled = 'Select leads first';
  static const String lastColumnRequired = 'Keep at least one column selected.';
  static const String formatUnavailable =
      'That format is not available on this plan.';
  static const String contactsInfo =
      'Contacts include name, phones, emails, website and address.';
  static const String legal =
      'Exports contain contact details found on public pages. Use them in line '
      'with the laws that apply to you.';
  static const String sizeUnder1Kb = 'under 1 KB';
  static const String sizeAboutPrefix = 'about ';
  static const String progress = 'Preparing export';

  // File-name validation. Errors are plain text with an info icon, never red.
  static const String fileNameEmpty = 'Enter a file name.';
  static const String fileNameTooLong = 'Use 60 characters or fewer.';
  static const String fileNameInvalid = 'Remove / \\ : * ? " < > |';
  static const String fileNameEdge = 'Do not start or end with a dot or space.';
  static const String fileNameReserved =
      'That name is reserved. Choose another.';

  /// "Export as CSV" — the label follows the selected format.
  static String exportLabel(String formatName) => '$exportPrefix $formatName';

  /// "Copy emails (31)".
  static String copyEmailsCount(int count) => '$copyEmails ($count)';

  /// "Copy phones (40)".
  static String copyPhonesCount(int count) => '$copyPhones ($count)';

  /// "42 leads · 5 columns · CSV · about 12 KB". VCF passes no [columns].
  static String summary({
    required int leads,
    int? columns,
    required String format,
    required String size,
  }) {
    return <String>[
      leads == 1 ? '1 lead' : '$leads leads',
      if (columns != null) columns == 1 ? '1 column' : '$columns columns',
      format,
      size,
    ].join(summarySeparator);
  }

  /// "Exported 42 leads as dentists-ahmedabad-leads-2026-11-29.csv".
  static String exportedToast(int count, String fileName) => count == 1
      ? 'Exported 1 lead as $fileName'
      : 'Exported $count leads as $fileName';

  /// The muted app-bar subtitle: "Saved leads · 128 leads".
  static String poolLine(String title, int count) =>
      '$title$summarySeparator${count == 1 ? '1 lead' : '$count leads'}';

  /// "about 12 KB".
  static String aboutSize(String size) => '$sizeAboutPrefix$size';

  /// "12 KB".
  static String sizeKb(int kb) => '$kb KB';

  /// "1.2 MB".
  static String sizeMb(String mb) => '$mb MB';
}

/// ClientHunt Pro paywall (`/pro`).
///
/// Every paywall string lives here. Prices are **not** among them: the store's
/// `PlanOffer.formattedPrice` is printed, and the derived labels take the
/// numbers that offer carries.
abstract final class ProStrings {
  static const String title = 'ClientHunt Pro';
  static const String subtitle = 'Find more leads, from more places.';

  /// The paywall's reason-aware subtitles, one per [LockReason].
  static const String reasonSocialSources =
      'Search Instagram, LinkedIn, Facebook and X';
  static const String reasonDeepSearch =
      'Scan business websites for contact emails';
  static const String reasonNoWebsite = 'Find businesses that have no website';
  static const String reasonMoreResults = 'See more results from every search';
  static const String reasonSavedLimit = 'Save as many leads as you like';
  static const String reasonDailyLimit = 'Search as often as you like';
  static const String reasonAdFree = 'Search without ads';
  static const String reasonSocialProfiles =
      'Unlock social profiles and their links';
  static const String reasonListLimit = 'Create as many lists as you like';

  // Plans.
  static const String planGroup = 'Choose a plan';
  static String trialLine(int days) => '$days-day free trial';
  static const String planYearly = 'Yearly';
  static const String planMonthly = 'Monthly';
  static const String planWeekly = 'Weekly';
  static const String bestValue = 'Best value';
  static const String billedEveryMonth = 'Billed every month';
  static const String billedEveryWeek = 'Billed every week';

  /// "Save 16%" — derived from the offer amounts, never written in a screen.
  static String savePercent(int percent) => 'Save $percent%';

  /// The yearly amount spread over twelve months, prefixed with "About".
  static String aboutPerMonth(String amount) => 'About $amount / month';

  /// A plan row's store price and its billing period.
  static String perPeriod(String price, String period) => '$price / $period';

  /// The sticky bar caption: the store price and the billing period.
  static String billedPrice(String price, String period) =>
      '$price billed $period';

  /// The price and period plus the renewal sentence.
  static String legalBilling(String price, String period) =>
      '$price billed $period. Renews automatically until you cancel.';

  // Actions and states.
  static const String continueLabel = 'Continue';
  static const String processing = 'Processing';
  static const String restore = 'Restore';
  static const String done = 'Done';
  static const String manageSubscription = 'Manage subscription';
  static const String loadingPlans = 'Loading plans…';
  static const String offersUnavailable = 'Plans are unavailable right now';
  static const String pendingNote =
      'Your purchase is pending. Pro unlocks when it completes.';
  static const String successTitle = "You're on Pro";
  static const String successBody =
      'Every Pro feature is unlocked on this device.';
  static const String alreadyProBody = 'Your subscription is active.';
  static const String renewedOnPrefix = 'Renews on';
  static const String endsOnPrefix = 'Ends on';
  static const String restoredNothing =
      'No active subscription found for this Google account.';
  static const String restoreFailed = 'Could not restore purchases. Try again.';
  static const String purchaseFailed = 'Purchase could not be completed.';
  static const String purchaseCancelled = 'Purchase cancelled.';
  static const String planUnavailable = 'That plan is no longer available.';
  static const String tryAgain = 'Try again';

  // Benefits and comparison.
  static const String includedHeader = 'Included in all plans';
  static const String comingSoon = 'Coming soon';
  static const String comparisonTitle = 'Free vs Pro comparison';
  static const String comparisonFeatureHeader = 'Feature';
  static const String comparisonFreeHeader = 'Free';
  static const String comparisonProHeader = 'Pro';

  static String benefitSources(String names) => 'Search $names';
  static const String benefitDeepSearch =
      'Deep search that scans websites for emails';
  static String benefitResults(int limit) => 'Up to $limit results per search';
  static const String benefitSavedUnlimited = 'Unlimited saved leads and lists';
  static String benefitSavedLimited(int leads, int lists) =>
      'Up to $leads saved leads and $lists lists';
  static String benefitSavedLimitedLists(int leads) =>
      'Up to $leads saved leads and unlimited lists';
  static const String benefitUnlimitedSearches = 'Search as often as you like';
  static const String benefitNoWebsite = 'Find businesses with no website';
  static const String benefitSocialProfiles =
      'Social profiles and links in exports';
  static const String benefitAdFree = 'Ad-free experience';

  /// The only approved use of "verify": a future capability, always badged
  /// "Coming soon". It describes the product, not our data.
  static const String aiVerifyFeature =
      'AI to organize, format and verify leads';

  static const String comparisonMaps = 'Maps leads';
  static const String comparisonSocial = 'Social sources';
  static const String comparisonDeep = 'Deep search';
  static const String comparisonResults = 'Results per search';
  static const String comparisonSaved = 'Saved leads';
  static const String comparisonLists = 'Lists';
  static const String comparisonSocialProfiles =
      'Social profiles and links in exports';
  static const String comparisonNoWebsite = 'No-website filter';
  static const String comparisonAds = 'Ads';
  static const String comparisonDash = '—';
  static const String comparisonUnlimited = 'Unlimited';
  static const String comparisonYes = 'Yes';
  static const String comparisonNo = 'No';

  // Social proof (debug builds only).
  static const String whatUsersSay = 'What users say';
  static const String playStore = 'Play store';
  static const String sampleReviewsCaption = 'Sample reviews for design only';

  // Footer and legal.
  static const String terms = 'Terms';
  static const String privacyPolicy = 'Privacy Policy';
  static const String restorePurchases = 'Restore purchases';
  static const String legalRenewal =
      'Subscription renews automatically until cancelled.';
  static const String legalCancel =
      'Cancel anytime in Google Play, in Subscriptions. Cancel before the '
      'renewal date to avoid the next charge.';
}

/// Settings (`/settings`).
abstract final class SettingsStrings {
  static const String title = 'Settings';
  static const String proCardTitle = 'ClientHunt Pro';
  static const String proCardBody = 'Unlock social sources and unlimited leads';
  static const String goPro = 'Go Pro';
  static const String manage = 'Manage';
  static const String manageSubscription = 'Manage subscription';

  static const String appearance = 'Appearance';
  static const String theme = 'Theme';
  static const String themeLight = 'Light';
  static const String themeDark = 'Dark';
  static const String themeSystem = 'System';
  static const String defaultCountry = 'Default country';

  static const String searchDefaults = 'Search defaults';
  static const String defaultSources = 'Default sources';
  static const String maxResults = 'Max results per search';
  static const String removeDuplicates = 'Remove duplicates';
  static const String skipSaved = 'Skip leads I already saved';

  static const String dataStorage = 'Data and storage';
  static const String storageUsed = 'Storage used';
  static const String exportAllSaved = 'Export all saved leads';
  static const String clearSearchHistory = 'Clear search history';
  static const String clearSavedLeads = 'Clear all saved leads';
  static const String resetSettings = 'Reset settings to defaults';
  static const String storedOnDevice =
      'Your leads are stored only on this device.';

  static const String privacyAds = 'Privacy and ads';
  static const String adPersonalization = 'Ad personalization';
  static const String resetAdId = 'Reset advertising ID';
  static const String privacyChoices = 'Privacy choices';

  static const String support = 'Support';
  static const String rateApp = 'Rate ClientHunt';
  static const String shareApp = 'Share the app';
  static const String sendFeedback = 'Send feedback';
  static const String contactSupport = 'Contact support';
  static const String helpFaq = 'Help and FAQ';

  static const String aboutLegal = 'About and legal';
  static const String privacyPolicy = 'Privacy Policy';
  static const String termsOfUse = 'Terms of Use';
  static const String licenses = 'Open source licenses';
  static const String appVersion = 'App version';

  static const String moreCountries = 'More countries coming soon';
  static const String storedOnDeviceCaption =
      'Your leads are stored only on this device.';
  static const String adPersonalizationNote =
      'Personalized ads use your advertising ID.';
  static const String shareMessage =
      'I use ClientHunt to find local business leads. Get it on Google Play: ';
  static const String developerTools = 'Developer tools';
  static const String designGallery = 'Design gallery and scenarios';
  static const String lastSourceRequired = 'Keep at least one source selected.';

  /// Header under the Pro card: the plan and its renewal shape.
  static String planRenews(String plan, String date) =>
      '$plan · Renews on $date';
  static String planEnds(String plan, String date) => '$plan · Ends on $date';

  // Confirmations.
  static const String clearHistoryTitle = 'Clear search history?';
  static const String clearHistoryBody = 'Your saved leads are not affected.';
  static String clearSavedTitle(int count) => count == 1
      ? 'Delete all 1 saved lead?'
      : 'Delete all $count saved leads?';
  static const String clearSavedBody =
      'Their notes and tags are deleted too. Your lists are kept but become '
      "empty. This can't be undone.";
  static const String clearSavedConfirm = 'Delete all';
  static const String resetTitle = 'Reset settings?';
  static const String resetBody =
      'Your saved leads, history and subscription are not affected.';
  static const String resetConfirm = 'Reset';

  // Toasts.
  static const String historyClearedToast = 'Search history cleared';
  static String leadsClearedToast(int count) =>
      count == 1 ? 'Deleted 1 saved lead.' : 'Deleted $count saved leads.';
  static const String settingsResetToast = 'Settings reset to defaults';
  static const String noSavedLeads = 'No saved leads to export.';
  static const String settingUpdatedToast = 'Setting updated';
  static const String privacyOptionsUnavailable =
      'Privacy choices are not available right now.';
  static const String shareMessageFallback =
      'I use ClientHunt to find local business leads.';
}

/// **SAMPLE DATA FLAG.**
///
/// The paywall mockup shows three invented reviews and a 4.7 rating. They are
/// design-only and **must be replaced with real Play Store data before release**.
///
/// The flag follows [kDebugMode]: sample reviews and the sample rating render in
/// debug builds only, so a release build shows no social proof at all rather than
/// shipping invented testimonials. Replace this flag *and* [kSampleProReviews]
/// with real, fetched reviews before launch.
const bool kShowSampleProReviews = kDebugMode;

/// **SAMPLE DATA — do not ship.** The invented store rating shown beside the
/// sample reviews. It is rendered only when [kShowSampleProReviews] is true.
const String kSampleProRating = '4.7';

/// Labels for the debug-only device checks in the design gallery.
///
/// The gallery never ships, but its copy still lives here like every other
/// string, so a wording change never needs two files.
abstract final class DebugStrings {
  /// The pack inspector's section title in the design gallery.
  static const String packsTitle = 'City packs';

  /// What the pack inspector shows and why it is debug-only.
  static const String packsSubtitle =
      'Bundled, hash-checked and opened read-only. Debug only; the app never '
      'shows this screen.';

  /// Shown when the build has no packs (a fresh checkout).
  static const String packsEmpty =
      'No packs in this build. Run tools/pack_builder/build.py --all.';

  static const String packsManifestMissing = 'manifest could not be read';
  static const String deviceChecks = 'Device checks';
  static const String deviceChecksHint =
      'Debug only. These act on this device: notifications, the store answer, '
      'the last check and the clock.';
  static const String showTestReminderNow = 'Show test reminder now';
  static const String forceStoreResult = 'Force store result';

  /// How old the last successful store check should pretend to be.
  ///
  /// "Check", not "verification": the app never claims our contact data is
  /// verified, and one word for both would blur that promise.
  static const String setCheckAge = 'Set store check age';
  static const String clockOffset = 'Clock offset (days)';
  static const String needsRealLaunch =
      'Needs a real launch: this build has no platform store.';
  static const String testReminderBody = 'Posted by the debug controls';
  static const String testReminderLeadName = 'Test lead';

  /// The six or seven minute follow-up used to test delivery by hand.
  static String scheduleTestReminder(int minutes) =>
      'Schedule test reminder in $minutes minutes';
  static String testReminderPosted(String permission) =>
      'Test reminder posted (permission: $permission).';
  static String testReminderScheduled(int minutes, String permission) =>
      'Test reminder scheduled in $minutes minutes '
      '(permission: $permission).';
  static String checkAgeSet(int hours) =>
      'Last store check is now $hours hours old.';
  static String storeAnswerSet(String answer) => 'Store answer: $answer.';
  static String hours(int hours) => '$hours h';
  static String days(int days) => days == 0 ? '0 (real)' : '+$days';
}

/// **SAMPLE DATA — do not ship.** Invented review copy, names and roles from the
/// paywall mockup. Replace with real reviews before release.
const List<({String text, String name, String role, String initials})>
kSampleProReviews = <({String text, String name, String role, String initials})>[
  (
    text:
        'Exporting 200 clinic contacts directly into Excel with usable email '
        'addresses saved me over 15 hours of manual lookup this week alone.',
    name: 'Amit K.',
    role: 'Agency Owner',
    initials: 'AK',
  ),
  (
    text:
        'The deep search feature pulls personal outreach emails from websites '
        'that other scrapers consistently miss. Worth every rupee.',
    name: 'Priya S.',
    role: 'B2B Consultant',
    initials: 'PS',
  ),
  (
    text:
        'Targeting local businesses with no website has been a goldmine for '
        'selling web design packages. Paid for the yearly plan on day one.',
    name: 'Rahul M.',
    role: 'Freelancer',
    initials: 'RM',
  ),
];
