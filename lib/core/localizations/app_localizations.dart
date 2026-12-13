import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_hr.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ru.dart';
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
/// import 'localizations/app_localizations.dart';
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
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('de'),
    Locale('fr'),
    Locale('hr'),
    Locale('ja'),
    Locale('ru'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Stashly'**
  String get appTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @locations.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get locations;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @item.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get item;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Match the device appearance'**
  String get themeSystemSubtitle;

  /// No description provided for @themeLightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Soft light surfaces'**
  String get themeLightSubtitle;

  /// No description provided for @themeDarkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deep charcoal surfaces'**
  String get themeDarkSubtitle;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// No description provided for @skipOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Skip onboarding'**
  String get skipOnboarding;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// Accessibility label for the onboarding Back button.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get previousPage;

  /// First line of the tagline on the launch screen, under the app name.
  ///
  /// In en, this message translates to:
  /// **'Stash it anywhere'**
  String get splashTaglineStash;

  /// Second line of the tagline on the launch screen.
  ///
  /// In en, this message translates to:
  /// **'Find it in seconds'**
  String get splashTaglineFind;

  /// No description provided for @getStartedLabel.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStartedLabel;

  /// No description provided for @onboardingRememberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remember where everything is.'**
  String get onboardingRememberTitle;

  /// No description provided for @onboardingRememberDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep track of your belongings and exactly where you put them.'**
  String get onboardingRememberDescription;

  /// No description provided for @onboardingRememberImageLabel.
  ///
  /// In en, this message translates to:
  /// **'A winter jacket stored at home, in the bedroom wardrobe on the top shelf'**
  String get onboardingRememberImageLabel;

  /// No description provided for @onboardingFindTitle.
  ///
  /// In en, this message translates to:
  /// **'Find it when you need it.'**
  String get onboardingFindTitle;

  /// No description provided for @onboardingFindDescription.
  ///
  /// In en, this message translates to:
  /// **'Search your items, browse locations, and get straight to where they are stored.'**
  String get onboardingFindDescription;

  /// No description provided for @onboardingFindImageLabel.
  ///
  /// In en, this message translates to:
  /// **'A search for a passport shows it in the office, desk, top drawer'**
  String get onboardingFindImageLabel;

  /// No description provided for @onboardingSpaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Your things. Your space.'**
  String get onboardingSpaceTitle;

  /// No description provided for @onboardingSpaceDescription.
  ///
  /// In en, this message translates to:
  /// **'Keep everything organized, easy to find, and always within reach.'**
  String get onboardingSpaceDescription;

  /// No description provided for @onboardingSpaceImageLabel.
  ///
  /// In en, this message translates to:
  /// **'An overview with counts of items, places, lent and missing things, and cards for the bedroom and garage'**
  String get onboardingSpaceImageLabel;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @loadingEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loadingEllipsis;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @move.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get move;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get reminder;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tomorrow;

  /// No description provided for @searchItems.
  ///
  /// In en, this message translates to:
  /// **'Search items'**
  String get searchItems;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Enter an item name, location, or tag'**
  String get searchHint;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @searchYourItems.
  ///
  /// In en, this message translates to:
  /// **'Search your items'**
  String get searchYourItems;

  /// No description provided for @searchYourItemsMessage.
  ///
  /// In en, this message translates to:
  /// **'Search for an item or tag to find where you stored it.'**
  String get searchYourItemsMessage;

  /// No description provided for @noItemsFound.
  ///
  /// In en, this message translates to:
  /// **'No items found'**
  String get noItemsFound;

  /// No description provided for @tryAnotherTagOrSearch.
  ///
  /// In en, this message translates to:
  /// **'Try another tag or search.'**
  String get tryAnotherTagOrSearch;

  /// No description provided for @tryDifferentSearchTerm.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term.'**
  String get tryDifferentSearchTerm;

  /// No description provided for @searchDidNotWork.
  ///
  /// In en, this message translates to:
  /// **'Search didn’t work'**
  String get searchDidNotWork;

  /// No description provided for @searching.
  ///
  /// In en, this message translates to:
  /// **'Searching'**
  String get searching;

  /// No description provided for @noLocationsYet.
  ///
  /// In en, this message translates to:
  /// **'No locations yet'**
  String get noLocationsYet;

  /// No description provided for @addLocation.
  ///
  /// In en, this message translates to:
  /// **'Add location'**
  String get addLocation;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @nothingAddedYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing added yet'**
  String get nothingAddedYet;

  /// No description provided for @startByAddingFirstItem.
  ///
  /// In en, this message translates to:
  /// **'Start by adding your first item.'**
  String get startByAddingFirstItem;

  /// No description provided for @couldNotLoadLocations.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load locations'**
  String get couldNotLoadLocations;

  /// No description provided for @couldNotLoadItems.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load items'**
  String get couldNotLoadItems;

  /// No description provided for @couldNotLoadYourSpace.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your space'**
  String get couldNotLoadYourSpace;

  /// No description provided for @couldNotLoadThisItem.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this item'**
  String get couldNotLoadThisItem;

  /// No description provided for @couldNotOpenThisItem.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open this item'**
  String get couldNotOpenThisItem;

  /// No description provided for @couldNotStartNewItem.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start a new item'**
  String get couldNotStartNewItem;

  /// No description provided for @nothingInsideYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Add an item stored here, or a smaller spot inside it like a shelf, drawer or box.'**
  String get nothingInsideYetMessage;

  /// No description provided for @noSmallerSpots.
  ///
  /// In en, this message translates to:
  /// **'No smaller spots inside yet.'**
  String get noSmallerSpots;

  /// No description provided for @noItemsHereYet.
  ///
  /// In en, this message translates to:
  /// **'No items here yet. Add your first item to this location.'**
  String get noItemsHereYet;

  /// No description provided for @newLocation.
  ///
  /// In en, this message translates to:
  /// **'New location'**
  String get newLocation;

  /// No description provided for @renameLocation.
  ///
  /// In en, this message translates to:
  /// **'Rename location'**
  String get renameLocation;

  /// No description provided for @locationNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Bedroom, Wardrobe, Top shelf'**
  String get locationNameHint;

  /// No description provided for @deleteLocationMessage.
  ///
  /// In en, this message translates to:
  /// **'This location is empty. This cannot be undone.'**
  String get deleteLocationMessage;

  /// No description provided for @chooseALocation.
  ///
  /// In en, this message translates to:
  /// **'Choose a location'**
  String get chooseALocation;

  /// No description provided for @opensLocationPicker.
  ///
  /// In en, this message translates to:
  /// **'Opens the location picker'**
  String get opensLocationPicker;

  /// No description provided for @goUpToAllLocations.
  ///
  /// In en, this message translates to:
  /// **'Go up to all locations'**
  String get goUpToAllLocations;

  /// No description provided for @upOneLevel.
  ///
  /// In en, this message translates to:
  /// **'Up one level'**
  String get upOneLevel;

  /// No description provided for @showAllLocations.
  ///
  /// In en, this message translates to:
  /// **'Show all locations'**
  String get showAllLocations;

  /// No description provided for @openLocationToChoose.
  ///
  /// In en, this message translates to:
  /// **'Open a location to choose it'**
  String get openLocationToChoose;

  /// No description provided for @createLocationFirst.
  ///
  /// In en, this message translates to:
  /// **'Create a location from the Locations screen first.'**
  String get createLocationFirst;

  /// No description provided for @youCanStoreHere.
  ///
  /// In en, this message translates to:
  /// **'You can store the item right here.'**
  String get youCanStoreHere;

  /// No description provided for @searchThisLevel.
  ///
  /// In en, this message translates to:
  /// **'Search this level'**
  String get searchThisLevel;

  /// No description provided for @searchThisLevelHint.
  ///
  /// In en, this message translates to:
  /// **'Office or Desk'**
  String get searchThisLevelHint;

  /// No description provided for @noMatchingLocations.
  ///
  /// In en, this message translates to:
  /// **'No matching locations'**
  String get noMatchingLocations;

  /// No description provided for @noMatchingLocationsMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another name, then tap a location to choose it.'**
  String get noMatchingLocationsMessage;

  /// No description provided for @opensThisLocation.
  ///
  /// In en, this message translates to:
  /// **'Opens this location'**
  String get opensThisLocation;

  /// No description provided for @newItem.
  ///
  /// In en, this message translates to:
  /// **'New item'**
  String get newItem;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editItem;

  /// No description provided for @saveItem.
  ///
  /// In en, this message translates to:
  /// **'Save item'**
  String get saveItem;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemName;

  /// No description provided for @itemNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. HDMI adapter'**
  String get itemNameHint;

  /// No description provided for @notesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesOptional;

  /// No description provided for @notesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. USB-C to HDMI'**
  String get notesHint;

  /// No description provided for @whatIsIt.
  ///
  /// In en, this message translates to:
  /// **'What is it?'**
  String get whatIsIt;

  /// No description provided for @whereIsIt.
  ///
  /// In en, this message translates to:
  /// **'Where is it?'**
  String get whereIsIt;

  /// No description provided for @shareItem.
  ///
  /// In en, this message translates to:
  /// **'Share item'**
  String get shareItem;

  /// No description provided for @deleteItemMessage.
  ///
  /// In en, this message translates to:
  /// **'It moves to the trash. You can restore it for 30 days.'**
  String get deleteItemMessage;

  /// No description provided for @couldNotShareItem.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not share this item.'**
  String get couldNotShareItem;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get added;

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get lastUpdated;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location unavailable'**
  String get locationUnavailable;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @photoNotFound.
  ///
  /// In en, this message translates to:
  /// **'Photo not found'**
  String get photoNotFound;

  /// No description provided for @updatingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Updating photo'**
  String get updatingPhoto;

  /// No description provided for @photoCannotBeShown.
  ///
  /// In en, this message translates to:
  /// **'This photo can’t be shown'**
  String get photoCannotBeShown;

  /// No description provided for @removePhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove photo?'**
  String get removePhotoTitle;

  /// No description provided for @removePhotoMessage.
  ///
  /// In en, this message translates to:
  /// **'The photo will be deleted from Stashly. The item stays.'**
  String get removePhotoMessage;

  /// No description provided for @photoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Photo removed.'**
  String get photoRemoved;

  /// No description provided for @photoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get photoAdded;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @deleteReminder.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder'**
  String get deleteReminder;

  /// No description provided for @removeReminder.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder'**
  String get removeReminder;

  /// No description provided for @noReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get noReminder;

  /// No description provided for @couldNotLoadReminder.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the reminder.'**
  String get couldNotLoadReminder;

  /// No description provided for @removeReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove reminder?'**
  String get removeReminderTitle;

  /// No description provided for @removeReminderMessage.
  ///
  /// In en, this message translates to:
  /// **'You won’t be notified about this item.'**
  String get removeReminderMessage;

  /// No description provided for @reminderRemoved.
  ///
  /// In en, this message translates to:
  /// **'Reminder removed.'**
  String get reminderRemoved;

  /// No description provided for @chooseTimeInFuture.
  ///
  /// In en, this message translates to:
  /// **'Choose a time in the future.'**
  String get chooseTimeInFuture;

  /// No description provided for @messageOptional.
  ///
  /// In en, this message translates to:
  /// **'Message (optional)'**
  String get messageOptional;

  /// No description provided for @reminderMessageHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Take it to the office'**
  String get reminderMessageHint;

  /// No description provided for @saveReminder.
  ///
  /// In en, this message translates to:
  /// **'Save reminder'**
  String get saveReminder;

  /// No description provided for @stashlyReminder.
  ///
  /// In en, this message translates to:
  /// **'Stashly Reminder'**
  String get stashlyReminder;

  /// No description provided for @shareLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location:'**
  String get shareLocationLabel;

  /// No description provided for @shareNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes:'**
  String get shareNotesLabel;

  /// No description provided for @remindersChannel.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersChannel;

  /// No description provided for @remindersChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminders you set for your items.'**
  String get remindersChannelDescription;

  /// No description provided for @startVoiceInput.
  ///
  /// In en, this message translates to:
  /// **'Start voice input'**
  String get startVoiceInput;

  /// No description provided for @stopVoiceInput.
  ///
  /// In en, this message translates to:
  /// **'Stop voice input'**
  String get stopVoiceInput;

  /// No description provided for @processingVoiceInput.
  ///
  /// In en, this message translates to:
  /// **'Processing voice input'**
  String get processingVoiceInput;

  /// No description provided for @voiceInputUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice input unavailable'**
  String get voiceInputUnavailable;

  /// No description provided for @microphonePermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission needed'**
  String get microphonePermissionNeeded;

  /// No description provided for @voiceInputFailed.
  ///
  /// In en, this message translates to:
  /// **'Voice input failed'**
  String get voiceInputFailed;

  /// No description provided for @microphonePermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required'**
  String get microphonePermissionTitle;

  /// No description provided for @microphonePermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Voice input needs the microphone. You can keep typing instead.'**
  String get microphonePermissionBody;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get listening;

  /// No description provided for @listeningEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get listeningEllipsis;

  /// No description provided for @addTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get addTag;

  /// No description provided for @addTagHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. cables'**
  String get addTagHint;

  /// No description provided for @noTagsYet.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get noTagsYet;

  /// No description provided for @couldNotLoadTags.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the tags.'**
  String get couldNotLoadTags;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get somethingWentWrong;

  /// No description provided for @couldNotOpenStorage.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not open its local storage.'**
  String get couldNotOpenStorage;

  /// No description provided for @couldNotStartUp.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not start up.'**
  String get couldNotStartUp;

  /// No description provided for @itemNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'This item no longer exists.'**
  String get itemNoLongerExists;

  /// No description provided for @locationNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'This location no longer exists.'**
  String get locationNoLongerExists;

  /// No description provided for @reminderNoLongerExists.
  ///
  /// In en, this message translates to:
  /// **'This reminder no longer exists.'**
  String get reminderNoLongerExists;

  /// No description provided for @enterItemName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the item.'**
  String get enterItemName;

  /// No description provided for @enterLocationName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the location.'**
  String get enterLocationName;

  /// No description provided for @enterTagName.
  ///
  /// In en, this message translates to:
  /// **'Enter a tag name.'**
  String get enterTagName;

  /// No description provided for @tagNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Tag names can be at most 32 characters.'**
  String get tagNameTooLong;

  /// No description provided for @tagAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'A tag with this name already exists.'**
  String get tagAlreadyExists;

  /// No description provided for @selectedLocationGone.
  ///
  /// In en, this message translates to:
  /// **'The selected location no longer exists.'**
  String get selectedLocationGone;

  /// No description provided for @cannotMoveLocationInsideItself.
  ///
  /// In en, this message translates to:
  /// **'A location cannot be moved inside itself.'**
  String get cannotMoveLocationInsideItself;

  /// No description provided for @moveOrDeleteInsideFirst.
  ///
  /// In en, this message translates to:
  /// **'Move or delete everything inside this location first.'**
  String get moveOrDeleteInsideFirst;

  /// No description provided for @locationNameExistsHere.
  ///
  /// In en, this message translates to:
  /// **'A location with this name already exists here.'**
  String get locationNameExistsHere;

  /// No description provided for @parentLocationGone.
  ///
  /// In en, this message translates to:
  /// **'The selected parent location no longer exists.'**
  String get parentLocationGone;

  /// No description provided for @notificationsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications are disabled. Enable notifications in Settings to receive reminders.'**
  String get notificationsDisabled;

  /// No description provided for @cameraAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'Camera access is required to take a photo. You can allow access in Settings or choose a photo from your gallery.'**
  String get cameraAccessRequired;

  /// No description provided for @photoAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'Photo access is required to choose a photo. You can allow access in Settings or take a photo instead.'**
  String get photoAccessRequired;

  /// No description provided for @noCameraAvailable.
  ///
  /// In en, this message translates to:
  /// **'No camera is available. Choose a photo from your gallery instead.'**
  String get noCameraAvailable;

  /// No description provided for @invalidImage.
  ///
  /// In en, this message translates to:
  /// **'This image can’t be used. Choose a different photo.'**
  String get invalidImage;

  /// No description provided for @couldNotGetPhoto.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not get the photo.'**
  String get couldNotGetPhoto;

  /// No description provided for @invalidPhotoFile.
  ///
  /// In en, this message translates to:
  /// **'This photo can’t be used. Choose a different one.'**
  String get invalidPhotoFile;

  /// No description provided for @microphonePermissionMessage.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required for voice input.'**
  String get microphonePermissionMessage;

  /// No description provided for @speechUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice input isn’t available on this device. You can still type.'**
  String get speechUnavailableMessage;

  /// No description provided for @speechFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Stashly couldn’t hear that. Try again or type instead.'**
  String get speechFailedMessage;

  /// No description provided for @remindersUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Reminders aren’t available on this device right now.'**
  String get remindersUnavailable;

  /// No description provided for @couldNotUpdateReminderNotification.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not update the reminder notification. Try again.'**
  String get couldNotUpdateReminderNotification;

  /// No description provided for @couldNotSaveItem.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not save the item.'**
  String get couldNotSaveItem;

  /// No description provided for @couldNotLoadItem.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load the item.'**
  String get couldNotLoadItem;

  /// No description provided for @couldNotLoadItemsGeneric.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load the items.'**
  String get couldNotLoadItemsGeneric;

  /// No description provided for @couldNotSearchItems.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not search your items.'**
  String get couldNotSearchItems;

  /// No description provided for @couldNotMoveItem.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not move the item.'**
  String get couldNotMoveItem;

  /// No description provided for @couldNotDeleteItem.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not delete the item.'**
  String get couldNotDeleteItem;

  /// No description provided for @couldNotSavePhoto.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not save the photo.'**
  String get couldNotSavePhoto;

  /// No description provided for @couldNotLoadPhoto.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load the photo.'**
  String get couldNotLoadPhoto;

  /// No description provided for @couldNotSaveLocation.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not save the location.'**
  String get couldNotSaveLocation;

  /// No description provided for @couldNotLoadLocation.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load the location.'**
  String get couldNotLoadLocation;

  /// No description provided for @couldNotLoadLocationsGeneric.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load the locations.'**
  String get couldNotLoadLocationsGeneric;

  /// No description provided for @couldNotDeleteLocation.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not delete the location.'**
  String get couldNotDeleteLocation;

  /// No description provided for @couldNotCheckLocationContents.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not check what is in this location.'**
  String get couldNotCheckLocationContents;

  /// No description provided for @couldNotSaveTag.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not save the tag.'**
  String get couldNotSaveTag;

  /// No description provided for @couldNotLoadTagsGeneric.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load your tags.'**
  String get couldNotLoadTagsGeneric;

  /// No description provided for @couldNotLoadItemTags.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load the tags.'**
  String get couldNotLoadItemTags;

  /// No description provided for @couldNotSaveTags.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not save the tags.'**
  String get couldNotSaveTags;

  /// No description provided for @couldNotRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not remove the tag.'**
  String get couldNotRemoveTag;

  /// No description provided for @couldNotSaveReminder.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not save the reminder.'**
  String get couldNotSaveReminder;

  /// No description provided for @couldNotLoadReminderGeneric.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load the reminder.'**
  String get couldNotLoadReminderGeneric;

  /// No description provided for @couldNotLoadReminders.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load your reminders.'**
  String get couldNotLoadReminders;

  /// No description provided for @couldNotRemoveReminder.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not remove the reminder.'**
  String get couldNotRemoveReminder;

  /// No description provided for @onboardingProgress.
  ///
  /// In en, this message translates to:
  /// **'Onboarding progress, step {step} of {total}'**
  String onboardingProgress(int step, int total);

  /// No description provided for @deleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String deleteNamed(String name);

  /// No description provided for @cannotDeleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Can’t delete “{name}”'**
  String cannotDeleteNamed(String name);

  /// No description provided for @deletedNamed.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{name}”.'**
  String deletedNamed(String name);

  /// No description provided for @movedToNamed.
  ///
  /// In en, this message translates to:
  /// **'Moved to “{name}”.'**
  String movedToNamed(String name);

  /// No description provided for @newLocationIn.
  ///
  /// In en, this message translates to:
  /// **'New location in {name}'**
  String newLocationIn(String name);

  /// No description provided for @nothingInsideNamed.
  ///
  /// In en, this message translates to:
  /// **'Nothing inside “{name}” yet'**
  String nothingInsideNamed(String name);

  /// No description provided for @noLocationsInsideNamed.
  ///
  /// In en, this message translates to:
  /// **'No locations inside “{name}”'**
  String noLocationsInsideNamed(String name);

  /// No description provided for @storeInNamed.
  ///
  /// In en, this message translates to:
  /// **'Store in “{name}”'**
  String storeInNamed(String name);

  /// No description provided for @goUpToNamed.
  ///
  /// In en, this message translates to:
  /// **'Go up to {name}'**
  String goUpToNamed(String name);

  /// No description provided for @openNamed.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String openNamed(String name);

  /// No description provided for @optionsForNamed.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String optionsForNamed(String name);

  /// No description provided for @renameNamed.
  ///
  /// In en, this message translates to:
  /// **'Rename {name}'**
  String renameNamed(String name);

  /// No description provided for @deleteNamedAction.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String deleteNamedAction(String name);

  /// No description provided for @deleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete item'**
  String get deleteItem;

  /// No description provided for @shareNamed.
  ///
  /// In en, this message translates to:
  /// **'Share {name}'**
  String shareNamed(String name);

  /// No description provided for @editNamed.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editNamed(String name);

  /// No description provided for @moveNamed.
  ///
  /// In en, this message translates to:
  /// **'Move {name}'**
  String moveNamed(String name);

  /// No description provided for @addPhotoOf.
  ///
  /// In en, this message translates to:
  /// **'Add photo of {name}'**
  String addPhotoOf(String name);

  /// No description provided for @photoOf.
  ///
  /// In en, this message translates to:
  /// **'Photo of {name}'**
  String photoOf(String name);

  /// No description provided for @photoOfIn.
  ///
  /// In en, this message translates to:
  /// **'Photo of {name} stored in {location}'**
  String photoOfIn(String name, String location);

  /// No description provided for @removeTagNamed.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} tag'**
  String removeTagNamed(String name);

  /// No description provided for @rememberItem.
  ///
  /// In en, this message translates to:
  /// **'Remember: {name}'**
  String rememberItem(String name);

  /// No description provided for @notificationItem.
  ///
  /// In en, this message translates to:
  /// **'Item: {name}'**
  String notificationItem(String name);

  /// No description provided for @notificationLocation.
  ///
  /// In en, this message translates to:
  /// **'Location: {path}'**
  String notificationLocation(String path);

  /// No description provided for @reminderSetFor.
  ///
  /// In en, this message translates to:
  /// **'Reminder set for {time}.'**
  String reminderSetFor(String time);

  /// No description provided for @reminderPassed.
  ///
  /// In en, this message translates to:
  /// **'{time} (passed)'**
  String reminderPassed(String time);

  /// No description provided for @reminderSemantics.
  ///
  /// In en, this message translates to:
  /// **'Reminder. {value}'**
  String reminderSemantics(String value);

  /// No description provided for @reminderSemanticsWithMessage.
  ///
  /// In en, this message translates to:
  /// **'Reminder. {value}. {message}'**
  String reminderSemanticsWithMessage(String value, String message);

  /// No description provided for @listeningWithText.
  ///
  /// In en, this message translates to:
  /// **'Listening, {text}'**
  String listeningWithText(String text);

  /// No description provided for @locationChoiceLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}, {value}'**
  String locationChoiceLabel(String label, String value);

  /// No description provided for @detailLabelValue.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String detailLabelValue(String label, String value);

  /// No description provided for @statCardLabel.
  ///
  /// In en, this message translates to:
  /// **'{value} {label}'**
  String statCardLabel(String value, String label);

  /// No description provided for @itemSemanticsLocation.
  ///
  /// In en, this message translates to:
  /// **'Location: {path}'**
  String itemSemanticsLocation(String path);

  /// No description provided for @itemSemanticsNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes: {notes}'**
  String itemSemanticsNotes(String notes);

  /// No description provided for @itemSemanticsTags.
  ///
  /// In en, this message translates to:
  /// **'Tags: {tags}'**
  String itemSemanticsTags(String tags);

  /// No description provided for @itemSemanticsAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String itemSemanticsAdded(String date);

  /// No description provided for @contentsAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String contentsAnd(String first, String second);

  /// No description provided for @locationNotEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'It still contains {contents}. Move or delete them first, then try again.'**
  String locationNotEmptyBody(String contents);

  /// No description provided for @itemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item} other{{count} items}}'**
  String itemCount(int count);

  /// No description provided for @locationCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 location} other{{count} locations}}'**
  String locationCount(int count);

  /// No description provided for @placeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 place} other{{count} places}}'**
  String placeCount(int count);

  /// No description provided for @searchResultsFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 result found} other{{count} results found}}'**
  String searchResultsFound(int count);

  /// No description provided for @remindMeOn.
  ///
  /// In en, this message translates to:
  /// **'Remind me on'**
  String get remindMeOn;

  /// No description provided for @remindMeAt.
  ///
  /// In en, this message translates to:
  /// **'Remind me at'**
  String get remindMeAt;

  /// No description provided for @namedSelected.
  ///
  /// In en, this message translates to:
  /// **'{name} selected.'**
  String namedSelected(String name);

  /// Opens the QR scanner that finds a location from a printed label.
  ///
  /// In en, this message translates to:
  /// **'Scan label'**
  String get scanLabel;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at a Stashly QR label'**
  String get scanHint;

  /// No description provided for @scanChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking label…'**
  String get scanChecking;

  /// No description provided for @scanNotStashlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Not a Stashly label'**
  String get scanNotStashlyTitle;

  /// No description provided for @scanNotStashlyMessage.
  ///
  /// In en, this message translates to:
  /// **'Only QR labels made in Stashly open a location. Try another label.'**
  String get scanNotStashlyMessage;

  /// No description provided for @scanLocationMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'This location no longer exists'**
  String get scanLocationMissingTitle;

  /// No description provided for @scanLocationMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'It was probably deleted after the label was printed.'**
  String get scanLocationMissingMessage;

  /// No description provided for @scanErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open this label'**
  String get scanErrorTitle;

  /// No description provided for @cameraPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera access needed'**
  String get cameraPermissionTitle;

  /// No description provided for @cameraPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in Settings to scan QR labels.'**
  String get cameraPermissionBody;

  /// No description provided for @cameraUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera isn’t available'**
  String get cameraUnavailableTitle;

  /// No description provided for @cameraUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'You can still find things with search or by browsing locations.'**
  String get cameraUnavailableBody;

  /// No description provided for @flashlight.
  ///
  /// In en, this message translates to:
  /// **'Flashlight'**
  String get flashlight;

  /// Action that shows the printable QR label for a location.
  ///
  /// In en, this message translates to:
  /// **'QR label'**
  String get qrLabel;

  /// No description provided for @qrLabelHint.
  ///
  /// In en, this message translates to:
  /// **'Print it and stick it on the box or shelf. Scanning it opens this location.'**
  String get qrLabelHint;

  /// No description provided for @printLabel.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get printLabel;

  /// No description provided for @shareLabelPdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get shareLabelPdf;

  /// Short text printed under the QR code on a paper label.
  ///
  /// In en, this message translates to:
  /// **'Scan with Stashly'**
  String get labelCaption;

  /// No description provided for @labelFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create the label. Try again.'**
  String get labelFailed;

  /// No description provided for @scanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get scanAgain;

  /// No description provided for @movedToTrashNamed.
  ///
  /// In en, this message translates to:
  /// **'Moved “{name}” to the trash.'**
  String movedToTrashNamed(String name);

  /// No description provided for @restoredNamed.
  ///
  /// In en, this message translates to:
  /// **'Restored “{name}”.'**
  String restoredNamed(String name);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @trash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trash;

  /// No description provided for @trashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted items, kept for 30 days'**
  String get trashSubtitle;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The trash is empty'**
  String get trashEmptyTitle;

  /// No description provided for @trashEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Deleted items stay here for 30 days, then they are removed for good.'**
  String get trashEmptyMessage;

  /// No description provided for @trashInfo.
  ///
  /// In en, this message translates to:
  /// **'Items here are deleted for good 30 days after you delete them.'**
  String get trashInfo;

  /// No description provided for @trashDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Removed today} one{1 day left} other{{count} days left}}'**
  String trashDaysLeft(int count);

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreNamed.
  ///
  /// In en, this message translates to:
  /// **'Restore “{name}”'**
  String restoreNamed(String name);

  /// No description provided for @deleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete forever'**
  String get deleteForever;

  /// No description provided for @deleteForeverNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” forever'**
  String deleteForeverNamed(String name);

  /// No description provided for @deleteForeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” forever?'**
  String deleteForeverTitle(String name);

  /// No description provided for @deleteForeverMessage.
  ///
  /// In en, this message translates to:
  /// **'Its photos, tags, reminders and history are deleted too. This cannot be undone.'**
  String get deleteForeverMessage;

  /// No description provided for @deletedForeverNamed.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{name}” for good.'**
  String deletedForeverNamed(String name);

  /// No description provided for @emptyTrash.
  ///
  /// In en, this message translates to:
  /// **'Empty trash'**
  String get emptyTrash;

  /// No description provided for @emptyTrashTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty the trash?'**
  String get emptyTrashTitle;

  /// No description provided for @emptyTrashMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item is} other{{count} items are}} deleted for good. This cannot be undone.'**
  String emptyTrashMessage(int count);

  /// No description provided for @trashEmptied.
  ///
  /// In en, this message translates to:
  /// **'Trash emptied.'**
  String get trashEmptied;

  /// No description provided for @couldNotLoadTrash.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the trash'**
  String get couldNotLoadTrash;

  /// No description provided for @dataSection.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get dataSection;

  /// No description provided for @deleteLocationTrashedNote.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 item from it in the trash is} other{{count} items from it in the trash are}} deleted for good too.'**
  String deleteLocationTrashedNote(int count);

  /// No description provided for @couldNotRestoreItem.
  ///
  /// In en, this message translates to:
  /// **'Stashly couldn’t restore the item.'**
  String get couldNotRestoreItem;

  /// No description provided for @couldNotLoadTrashMessage.
  ///
  /// In en, this message translates to:
  /// **'Stashly couldn’t load the trash.'**
  String get couldNotLoadTrashMessage;

  /// No description provided for @itemStatus.
  ///
  /// In en, this message translates to:
  /// **'{status, select, lent{Lent out} missing{Missing} other{In place}}'**
  String itemStatus(String status);

  /// No description provided for @statusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusTitle;

  /// No description provided for @lendItem.
  ///
  /// In en, this message translates to:
  /// **'Lend'**
  String get lendItem;

  /// No description provided for @lendTitle.
  ///
  /// In en, this message translates to:
  /// **'Lend “{name}”'**
  String lendTitle(String name);

  /// No description provided for @lentToLabel.
  ///
  /// In en, this message translates to:
  /// **'Who has it?'**
  String get lentToLabel;

  /// No description provided for @lentToHint.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get lentToHint;

  /// No description provided for @returnBy.
  ///
  /// In en, this message translates to:
  /// **'Due back'**
  String get returnBy;

  /// No description provided for @returnByNone.
  ///
  /// In en, this message translates to:
  /// **'No return date'**
  String get returnByNone;

  /// No description provided for @clearReturnDate.
  ///
  /// In en, this message translates to:
  /// **'Remove return date'**
  String get clearReturnDate;

  /// No description provided for @remindOnReturnDate.
  ///
  /// In en, this message translates to:
  /// **'Remind me that day'**
  String get remindOnReturnDate;

  /// No description provided for @lentToNamed.
  ///
  /// In en, this message translates to:
  /// **'Lent to {person}'**
  String lentToNamed(String person);

  /// No description provided for @lentUntilDate.
  ///
  /// In en, this message translates to:
  /// **'Due back {date}'**
  String lentUntilDate(String date);

  /// No description provided for @overdueSince.
  ///
  /// In en, this message translates to:
  /// **'Overdue since {date}'**
  String overdueSince(String date);

  /// No description provided for @markReturned.
  ///
  /// In en, this message translates to:
  /// **'It’s back'**
  String get markReturned;

  /// No description provided for @markMissing.
  ///
  /// In en, this message translates to:
  /// **'Can’t find it'**
  String get markMissing;

  /// No description provided for @markFound.
  ///
  /// In en, this message translates to:
  /// **'Found it'**
  String get markFound;

  /// No description provided for @foundWhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Where was it?'**
  String get foundWhereTitle;

  /// No description provided for @foundSamePlace.
  ///
  /// In en, this message translates to:
  /// **'Where it belongs'**
  String get foundSamePlace;

  /// No description provided for @foundElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Somewhere else…'**
  String get foundElsewhere;

  /// No description provided for @statusLentMessage.
  ///
  /// In en, this message translates to:
  /// **'Lent “{name}” to {person}.'**
  String statusLentMessage(String name, String person);

  /// No description provided for @statusReturnedMessage.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is back.'**
  String statusReturnedMessage(String name);

  /// No description provided for @statusMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'Marked “{name}” as missing.'**
  String statusMissingMessage(String name);

  /// No description provided for @statusFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Glad you found “{name}”!'**
  String statusFoundMessage(String name);

  /// No description provided for @lendReminderMessage.
  ///
  /// In en, this message translates to:
  /// **'Get “{name}” back from {person}'**
  String lendReminderMessage(String name, String person);

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyCreated.
  ///
  /// In en, this message translates to:
  /// **'Added to {path}'**
  String historyCreated(String path);

  /// No description provided for @historyCreatedNoPath.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get historyCreatedNoPath;

  /// No description provided for @historyMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved to {path}'**
  String historyMoved(String path);

  /// No description provided for @historyMovedFrom.
  ///
  /// In en, this message translates to:
  /// **'from {path}'**
  String historyMovedFrom(String path);

  /// No description provided for @historyLent.
  ///
  /// In en, this message translates to:
  /// **'Lent to {person}'**
  String historyLent(String person);

  /// No description provided for @historyReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get historyReturned;

  /// No description provided for @historyMissing.
  ///
  /// In en, this message translates to:
  /// **'Marked as missing'**
  String get historyMissing;

  /// No description provided for @historyFound.
  ///
  /// In en, this message translates to:
  /// **'Found again'**
  String get historyFound;

  /// No description provided for @historyTrashed.
  ///
  /// In en, this message translates to:
  /// **'Moved to the trash'**
  String get historyTrashed;

  /// No description provided for @historyRestored.
  ///
  /// In en, this message translates to:
  /// **'Restored from the trash'**
  String get historyRestored;

  /// No description provided for @historyShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get historyShowAll;

  /// No description provided for @historyShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get historyShowLess;

  /// No description provided for @itemSemanticsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String itemSemanticsStatus(String status);

  /// No description provided for @enterBorrower.
  ///
  /// In en, this message translates to:
  /// **'Enter who has the item.'**
  String get enterBorrower;

  /// No description provided for @couldNotUpdateItem.
  ///
  /// In en, this message translates to:
  /// **'Stashly couldn’t update the item.'**
  String get couldNotUpdateItem;

  /// No description provided for @couldNotLoadHistory.
  ///
  /// In en, this message translates to:
  /// **'Stashly couldn’t load the history.'**
  String get couldNotLoadHistory;

  /// No description provided for @photoPosition.
  ///
  /// In en, this message translates to:
  /// **'Photo {index} of {total}'**
  String photoPosition(int index, int total);

  /// No description provided for @coverPhoto.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get coverPhoto;

  /// No description provided for @setAsCover.
  ///
  /// In en, this message translates to:
  /// **'Make cover'**
  String get setAsCover;

  /// No description provided for @coverChanged.
  ///
  /// In en, this message translates to:
  /// **'Cover photo changed.'**
  String get coverChanged;

  /// No description provided for @closePhotoViewer.
  ///
  /// In en, this message translates to:
  /// **'Close photo'**
  String get closePhotoViewer;

  /// No description provided for @maxPhotosReached.
  ///
  /// In en, this message translates to:
  /// **'This item already has 8 photos.'**
  String get maxPhotosReached;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get backupTitle;

  /// No description provided for @backupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save everything to one file, or restore it'**
  String get backupSubtitle;

  /// No description provided for @backupIntro.
  ///
  /// In en, this message translates to:
  /// **'Stashly keeps everything on this device. A backup puts it all in one file you can keep somewhere safe.'**
  String get backupIntro;

  /// No description provided for @createBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Make a backup'**
  String get createBackupTitle;

  /// No description provided for @createBackupBody.
  ///
  /// In en, this message translates to:
  /// **'All locations, items, photos and history in one file. Save it to Files or a cloud drive, or send it to yourself.'**
  String get createBackupBody;

  /// No description provided for @createBackup.
  ///
  /// In en, this message translates to:
  /// **'Make backup'**
  String get createBackup;

  /// No description provided for @lastBackupOn.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String lastBackupOn(String date);

  /// No description provided for @noBackupYet.
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get noBackupYet;

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup created.'**
  String get backupCreated;

  /// No description provided for @backingUp.
  ///
  /// In en, this message translates to:
  /// **'Making backup…'**
  String get backingUp;

  /// No description provided for @restoreBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get restoreBackupTitle;

  /// No description provided for @restoreBackupBody.
  ///
  /// In en, this message translates to:
  /// **'Replaces everything in Stashly with the contents of a backup file.'**
  String get restoreBackupBody;

  /// No description provided for @chooseBackup.
  ///
  /// In en, this message translates to:
  /// **'Choose backup file'**
  String get chooseBackup;

  /// No description provided for @checkingBackup.
  ///
  /// In en, this message translates to:
  /// **'Checking backup…'**
  String get checkingBackup;

  /// No description provided for @restoringBackup.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get restoringBackup;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the backup from {date}?'**
  String restoreConfirmTitle(String date);

  /// No description provided for @restoreConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'It contains {items} and {photos}. Everything currently in Stashly is replaced. This cannot be undone.'**
  String restoreConfirmMessage(String items, String photos);

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreConfirm;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get backupRestored;

  /// No description provided for @photoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 photo} other{{count} photos}}'**
  String photoCount(int count);

  /// No description provided for @notABackup.
  ///
  /// In en, this message translates to:
  /// **'This file isn’t a Stashly backup.'**
  String get notABackup;

  /// No description provided for @newerBackup.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a newer version of Stashly. Update the app first.'**
  String get newerBackup;

  /// No description provided for @createBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Stashly couldn’t create the backup.'**
  String get createBackupFailed;

  /// No description provided for @restoreBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Stashly couldn’t restore the backup. Your data was not changed.'**
  String get restoreBackupFailed;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @noActivityYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing has happened yet'**
  String get noActivityYet;

  /// No description provided for @noActivityYetMessage.
  ///
  /// In en, this message translates to:
  /// **'Added, moved, lent and deleted items will show up here.'**
  String get noActivityYetMessage;

  /// No description provided for @couldNotLoadActivity.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load the history'**
  String get couldNotLoadActivity;

  /// No description provided for @activityInTrash.
  ///
  /// In en, this message translates to:
  /// **'In the trash'**
  String get activityInTrash;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get navPlaces;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @stashAnItem.
  ///
  /// In en, this message translates to:
  /// **'Stash an item'**
  String get stashAnItem;

  /// No description provided for @ageNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get ageNow;

  /// No description provided for @ageMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count}m'**
  String ageMinutes(int count);

  /// No description provided for @ageHours.
  ///
  /// In en, this message translates to:
  /// **'{count}h'**
  String ageHours(int count);

  /// No description provided for @ageDays.
  ///
  /// In en, this message translates to:
  /// **'{count}d'**
  String ageDays(int count);

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Find keys, cables, passport…'**
  String get homeSearchHint;

  /// No description provided for @stashAnItemHint.
  ///
  /// In en, this message translates to:
  /// **'Snap it, name it, place it'**
  String get stashAnItemHint;

  /// No description provided for @scanLabelShort.
  ///
  /// In en, this message translates to:
  /// **'Open a box'**
  String get scanLabelShort;

  /// No description provided for @statItemsShort.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get statItemsShort;

  /// No description provided for @statPlacesShort.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get statPlacesShort;

  /// No description provided for @statLentShort.
  ///
  /// In en, this message translates to:
  /// **'Lent out'**
  String get statLentShort;

  /// No description provided for @statMissingShort.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get statMissingShort;

  /// No description provided for @yourSpaces.
  ///
  /// In en, this message translates to:
  /// **'Your spaces'**
  String get yourSpaces;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @spaceSummary.
  ///
  /// In en, this message translates to:
  /// **'{items} · {spots}'**
  String spaceSummary(String items, String spots);

  /// No description provided for @spotCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot} other{{count} spots}}'**
  String spotCount(int count);

  /// No description provided for @recentlyStashed.
  ///
  /// In en, this message translates to:
  /// **'Recently stashed'**
  String get recentlyStashed;

  /// No description provided for @addFirstPlace.
  ///
  /// In en, this message translates to:
  /// **'Add your first place'**
  String get addFirstPlace;

  /// No description provided for @addFirstPlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Rooms, cupboards and boxes become addresses for your things.'**
  String get addFirstPlaceHint;

  /// No description provided for @roomBedroom.
  ///
  /// In en, this message translates to:
  /// **'Bedroom'**
  String get roomBedroom;

  /// No description provided for @roomLivingRoom.
  ///
  /// In en, this message translates to:
  /// **'Living room'**
  String get roomLivingRoom;

  /// No description provided for @roomKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get roomKitchen;

  /// No description provided for @roomGarage.
  ///
  /// In en, this message translates to:
  /// **'Garage'**
  String get roomGarage;

  /// No description provided for @roomOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get roomOffice;

  /// No description provided for @roomStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get roomStorage;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterHasPhoto.
  ///
  /// In en, this message translates to:
  /// **'Has photo'**
  String get filterHasPhoto;

  /// No description provided for @recentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recentSearches;

  /// No description provided for @clearRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearRecentSearches;

  /// No description provided for @removeRecentSearch.
  ///
  /// In en, this message translates to:
  /// **'Remove “{query}” from recent'**
  String removeRecentSearch(String query);

  /// No description provided for @browseByTag.
  ///
  /// In en, this message translates to:
  /// **'Browse by tag'**
  String get browseByTag;

  /// No description provided for @needsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get needsAttention;

  /// No description provided for @lentToUntil.
  ///
  /// In en, this message translates to:
  /// **'Lent to {person} · due {date}'**
  String lentToUntil(String person, String date);

  /// No description provided for @missingLastIn.
  ///
  /// In en, this message translates to:
  /// **'Missing · last in {place}'**
  String missingLastIn(String place);

  /// No description provided for @placesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Where your things live'**
  String get placesSubtitle;

  /// No description provided for @exampleSpot.
  ///
  /// In en, this message translates to:
  /// **'Wardrobe · Top shelf'**
  String get exampleSpot;

  /// No description provided for @mapOutYourHome.
  ///
  /// In en, this message translates to:
  /// **'Map out your home'**
  String get mapOutYourHome;

  /// No description provided for @mapOutYourHomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Places hold rooms, rooms hold spots — so every item gets an exact address you can find again.'**
  String get mapOutYourHomeMessage;

  /// No description provided for @startWithARoom.
  ///
  /// In en, this message translates to:
  /// **'Start with a room'**
  String get startWithARoom;

  /// No description provided for @addARoom.
  ///
  /// In en, this message translates to:
  /// **'Add a room'**
  String get addARoom;

  /// No description provided for @addRoomNamed.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String addRoomNamed(String name);

  /// No description provided for @customLocation.
  ///
  /// In en, this message translates to:
  /// **'Custom location'**
  String get customLocation;

  /// No description provided for @addedNamed.
  ///
  /// In en, this message translates to:
  /// **'Added “{name}”.'**
  String addedNamed(String name);

  /// No description provided for @exampleItemJacket.
  ///
  /// In en, this message translates to:
  /// **'Winter jacket'**
  String get exampleItemJacket;

  /// No description provided for @exampleItemPassport.
  ///
  /// In en, this message translates to:
  /// **'Passport'**
  String get exampleItemPassport;

  /// No description provided for @exampleFindPath.
  ///
  /// In en, this message translates to:
  /// **'Office → Desk → Top drawer'**
  String get exampleFindPath;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About Stashly'**
  String get aboutApp;

  /// No description provided for @helpSection.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get helpSection;

  /// Settings row that opens the first-launch tour again.
  ///
  /// In en, this message translates to:
  /// **'Watch the intro again'**
  String get replayTour;

  /// No description provided for @replayTourSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A quick tour of what Stashly can do'**
  String get replayTourSubtitle;

  /// Shown on Home after Back on Android; a second Back within two seconds closes the app.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get pressBackAgainToExit;

  /// No description provided for @aboutDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get aboutDeveloper;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersion;

  /// No description provided for @aboutReleaseYear.
  ///
  /// In en, this message translates to:
  /// **'Release year'**
  String get aboutReleaseYear;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @movingMode.
  ///
  /// In en, this message translates to:
  /// **'Moving mode'**
  String get movingMode;

  /// No description provided for @movingIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Moving house?'**
  String get movingIntroTitle;

  /// No description provided for @movingIntroMessage.
  ///
  /// In en, this message translates to:
  /// **'Number your boxes, print all their labels in one go and tick them off as you unpack.'**
  String get movingIntroMessage;

  /// No description provided for @startMove.
  ///
  /// In en, this message translates to:
  /// **'Start a move'**
  String get startMove;

  /// No description provided for @yourMoves.
  ///
  /// In en, this message translates to:
  /// **'Your moves'**
  String get yourMoves;

  /// No description provided for @moveName.
  ///
  /// In en, this message translates to:
  /// **'Name of the move'**
  String get moveName;

  /// No description provided for @defaultMoveName.
  ///
  /// In en, this message translates to:
  /// **'My move'**
  String get defaultMoveName;

  /// No description provided for @numberOfBoxes.
  ///
  /// In en, this message translates to:
  /// **'Number of boxes'**
  String get numberOfBoxes;

  /// No description provided for @createMove.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createMove;

  /// Name of a numbered moving box.
  ///
  /// In en, this message translates to:
  /// **'Box {number}'**
  String moveBoxName(int number);

  /// No description provided for @moveProgress.
  ///
  /// In en, this message translates to:
  /// **'{unpacked} of {total} unpacked'**
  String moveProgress(int unpacked, int total);

  /// No description provided for @printAllLabels.
  ///
  /// In en, this message translates to:
  /// **'Print all labels'**
  String get printAllLabels;

  /// No description provided for @shareAllLabels.
  ///
  /// In en, this message translates to:
  /// **'Share labels as PDF'**
  String get shareAllLabels;

  /// No description provided for @addBoxes.
  ///
  /// In en, this message translates to:
  /// **'Add boxes'**
  String get addBoxes;

  /// No description provided for @howManyBoxes.
  ///
  /// In en, this message translates to:
  /// **'How many boxes?'**
  String get howManyBoxes;

  /// No description provided for @boxUnpacked.
  ///
  /// In en, this message translates to:
  /// **'{name}, unpacked'**
  String boxUnpacked(String name);

  /// No description provided for @boxNotUnpacked.
  ///
  /// In en, this message translates to:
  /// **'{name}, not unpacked yet'**
  String boxNotUnpacked(String name);

  /// No description provided for @removeEmptyBoxes.
  ///
  /// In en, this message translates to:
  /// **'Remove empty boxes'**
  String get removeEmptyBoxes;

  /// No description provided for @removeEmptyBoxesMessage.
  ///
  /// In en, this message translates to:
  /// **'Unpacked boxes with nothing left inside are removed. When no boxes are left, the move is removed too.'**
  String get removeEmptyBoxesMessage;

  /// No description provided for @boxesRemoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 box removed} other{{count} boxes removed}}'**
  String boxesRemoved(int count);

  /// No description provided for @moveDone.
  ///
  /// In en, this message translates to:
  /// **'Everything is unpacked. Welcome home!'**
  String get moveDone;

  /// No description provided for @emptyBox.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get emptyBox;

  /// No description provided for @couldNotLoadMoves.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not load your moves.'**
  String get couldNotLoadMoves;

  /// No description provided for @moveNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the move.'**
  String get moveNameRequired;

  /// No description provided for @moveBoxCountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose between 1 and 100 boxes.'**
  String get moveBoxCountInvalid;

  /// No description provided for @moveTooManyBoxes.
  ///
  /// In en, this message translates to:
  /// **'A move can have up to 300 boxes.'**
  String get moveTooManyBoxes;

  /// No description provided for @couldNotSaveMove.
  ///
  /// In en, this message translates to:
  /// **'Stashly could not save the move.'**
  String get couldNotSaveMove;

  /// No description provided for @openMovingMode.
  ///
  /// In en, this message translates to:
  /// **'Open moving mode'**
  String get openMovingMode;

  /// No description provided for @fewerBoxes.
  ///
  /// In en, this message translates to:
  /// **'Fewer boxes'**
  String get fewerBoxes;

  /// No description provided for @moreBoxes.
  ///
  /// In en, this message translates to:
  /// **'More boxes'**
  String get moreBoxes;

  /// No description provided for @preparingLabels.
  ///
  /// In en, this message translates to:
  /// **'Preparing labels…'**
  String get preparingLabels;

  /// No description provided for @looksLike.
  ///
  /// In en, this message translates to:
  /// **'Looks like:'**
  String get looksLike;

  /// No description provided for @useAsName.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}” as the name'**
  String useAsName(String name);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'fr',
    'hr',
    'ja',
    'ru',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'hr':
      return AppLocalizationsHr();
    case 'ja':
      return AppLocalizationsJa();
    case 'ru':
      return AppLocalizationsRu();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
