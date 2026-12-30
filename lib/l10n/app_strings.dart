/// All user-visible text lives here, in English and Arabic.
/// Screens read it through the [S] facade below, so a language switch only
/// touches this file and the locale stored in settings.

class S {
  S._();

  static String _lang = 'en';

  /// Called by the app root whenever the saved language changes.
  static void setLang(String lang) => _lang = lang == 'ar' ? 'ar' : 'en';

  static String get lang => _lang;
  static bool get isAr => _lang == 'ar';

  static String unitName(String key) => t('u_$key');

  static String t(String key) => _table[key] ?? _extra[key] ?? _en[key] ?? key;

  static Map<String, String> get _extra => isAr ? _extraAr : _extraEn;

  static Map<String, String> get _table => isAr ? _ar : _en;

  // Arabic keys for muscle groups. They are stored in the database, so they
  // never change with the UI language.
  static const List<String> muscleKeys = [
    'صدر',
    'ظهر',
    'كتف',
    'بايسبس',
    'ترايسبس',
    'رجل',
    'سمانة',
    'بطن',
    'أرداف',
    'كارديو',
    'جسم كامل',
  ];

  static const Map<String, String> _muscleEn = {
    'صدر': 'Chest',
    'ظهر': 'Back',
    'كتف': 'Shoulders',
    'بايسبس': 'Biceps',
    'ترايسبس': 'Triceps',
    'رجل': 'Legs',
    'سمانة': 'Calves',
    'بطن': 'Abs',
    'أرداف': 'Glutes',
    'كارديو': 'Cardio',
    'جسم كامل': 'Full body',
  };

  /// Localised label for a stored muscle-group key.
  static String muscle(String key) => isAr ? key : (_muscleEn[key] ?? key);

  /// Muscle groups in the current language, same order as [muscleKeys].
  static List<String> get muscleGroups =>
      muscleKeys.map(muscle).toList(growable: false);

  static String get appName => t('appName');
  static String get navHome => t('navHome');
  static String get navFood => t('navFood');
  static String get navGym => t('navGym');
  static String get navProgress => t('navProgress');
  static String get save => t('save');
  static String get cancel => t('cancel');
  static String get delete => t('delete');
  static String get add => t('add');
  static String get done => t('done');
  static String get search => t('search');
  static String get close => t('close');
  static String get retry => t('retry');
  static String get kcal => t('kcal');
  static String get protein => t('protein');
  static String get carbs => t('carbs');
  static String get fat => t('fat');
  static String get grams => t('grams');
  static String get todaySummary => t('todaySummary');
  static String get caloriesLeft => t('caloriesLeft');
  static String get caloriesConsumed => t('caloriesConsumed');
  static String get calorieGoalLabel => t('calorieGoalLabel');
  static String get lastWorkout => t('lastWorkout');
  static String get noWorkoutsYet => t('noWorkoutsYet');
  static String get noMealsToday => t('noMealsToday');
  static String get foodDiary => t('foodDiary');
  static String get addMeal => t('addMeal');
  static String get addByCamera => t('addByCamera');
  static String get addFromGallery => t('addFromGallery');
  static String get addEgyptianDish => t('addEgyptianDish');
  static String get addManual => t('addManual');
  static String get mealName => t('mealName');
  static String get unnamedMeal => t('unnamedMeal');
  static String get scanInProgress => t('scanInProgress');
  static String get scanFailed => t('scanFailed');
  static String get noApiKeyHint => t('noApiKeyHint');
  static String get estimateNote => t('estimateNote');
  static String get noMealsYet => t('noMealsYet');
  static String get dailyTotal => t('dailyTotal');
  static String get today => t('today');
  static String get pickDish => t('pickDish');
  static String get serving => t('serving');
  static String get exercises => t('exercises');
  static String get routines => t('routines');
  static String get restDoneTitle => t('restDoneTitle');
  static String get suggestNext => t('suggestNext');
  static String get repeatMeal => t('repeatMeal');
  static String get frequentFoods => t('frequentFoods');
  static String get streakCalendar => t('streakCalendar');
  static String get checkInTitle => t('checkInTitle');
  static String get weekReview => t('weekReview');
  static String get chartNeedsTwo => t('chartNeedsTwo');
  static String get chartEmpty => t('chartEmpty');
  static String get tabAbout => t('tabAbout');
  static String get tabHistory => t('tabHistory');
  static String get tabProgress => t('tabProgress');
  static String get tabRecords => t('tabRecords');
  static String get recordsTitle => t('recordsTitle');
  static String get recE1rm => t('recE1rm');
  static String get recMaxWeight => t('recMaxWeight');
  static String get recMaxReps => t('recMaxReps');
  static String get recMaxVolume => t('recMaxVolume');
  static String get recBestSet => t('recBestSet');
  static String get recNone => t('recNone');
  static String get chartE1rm => t('chartE1rm');
  static String get chartVolume => t('chartVolume');
  static String get sessionVolume => t('sessionVolume');
  static String get coachNote => t('coachNote');
  static String get coachGet => t('coachGet');
  static String get coachNeedsKey => t('coachNeedsKey');
  static String get coachFailed => t('coachFailed');
  static String get progressPhotos => t('progressPhotos');
  static String get progressPhotosHint => t('progressPhotosHint');
  static String get measurements => t('measurements');
  static String get measurementsHint => t('measurementsHint');
  static String get addMeasurement => t('addMeasurement');
  static String get waist => t('waist');
  static String get chest => t('chest');
  static String get arm => t('arm');
  static String get thigh => t('thigh');
  static String get noPhotosYet => t('noPhotosYet');
  static String get cm => t('cm');
  static String get exerciseTrend => t('exerciseTrend');
  static String get trendEst1rm => t('trendEst1rm');
  static String get trendPr => t('trendPr');
  static String get trendNewPr => t('trendNewPr');
  static String get trendNoData => t('trendNoData');
  static String get weekDaysLogged => t('weekDaysLogged');
  static String get weekAvgCalories => t('weekAvgCalories');
  static String get weekAvgProtein => t('weekAvgProtein');
  static String get weekWorkouts => t('weekWorkouts');
  static String get weekWeightChange => t('weekWeightChange');
  static String get checkInEasy => t('checkInEasy');
  static String get checkInRight => t('checkInRight');
  static String get checkInHard => t('checkInHard');
  static String get checkInDone => t('checkInDone');
  static String get foodLoggedLegend => t('foodLoggedLegend');
  static String get workoutLegend => t('workoutLegend');
  static String get weekdaysShort => t('weekdaysShort');
  static String get frequentFoodsHint => t('frequentFoodsHint');
  static String get repeatMealDone => t('repeatMealDone');
  static String get undo => t('undo');
  static String get restDoneBody => t('restDoneBody');
  static String get restChannel => t('restChannel');
  static String get history => t('history');
  static String get addExercise => t('addExercise');
  static String get exerciseNameEn => t('exerciseNameEn');
  static String get exerciseNameAr => t('exerciseNameAr');
  static String get muscleGroup => t('muscleGroup');
  static String get newRoutine => t('newRoutine');
  static String get routineName => t('routineName');
  static String get targetSets => t('targetSets');
  static String get targetReps => t('targetReps');
  static String get startEmptyWorkout => t('startEmptyWorkout');
  static String get startThisRoutine => t('startThisRoutine');
  static String get activeWorkout => t('activeWorkout');
  static String get finishWorkout => t('finishWorkout');
  static String get discardWorkout => t('discardWorkout');
  static String get addSet => t('addSet');
  static String get addToWorkout => t('addToWorkout');
  static String get setCol => t('setCol');
  static String get kgCol => t('kgCol');
  static String get repsCol => t('repsCol');
  static String get restTimer => t('restTimer');
  static String get start => t('start');
  static String get stop => t('stop');
  static String get restDone => t('restDone');
  static String get noExercisesInWorkout => t('noExercisesInWorkout');
  static String get emptyHistory => t('emptyHistory');
  static String get workoutOngoing => t('workoutOngoing');
  static String get caloriesLast7Days => t('caloriesLast7Days');
  static String get volumeLast8Weeks => t('volumeLast8Weeks');
  static String get workoutsCount => t('workoutsCount');
  static String get mealsCount => t('mealsCount');
  static String get noDataYet => t('noDataYet');
  static String get settings => t('settings');
  static String get dailyGoals => t('dailyGoals');
  static String get calorieGoal => t('calorieGoal');
  static String get proteinGoal => t('proteinGoal');
  static String get carbsGoal => t('carbsGoal');
  static String get fatGoal => t('fatGoal');
  static String get geminiApiKey => t('geminiApiKey');
  static String get geminiApiKeyHint => t('geminiApiKeyHint');
  static String get about => t('about');
  static String get aboutBody => t('aboutBody');
  static String get saved => t('saved');
  static String get language => t('language');
  static String get arabic => t('arabic');
  static String get english => t('english');
  static String get scanTitle => t('scanTitle');
  static String get scanAnalyzing => t('scanAnalyzing');
  static String get scanHint => t('scanHint');
  static String get scanErrorTitle => t('scanErrorTitle');
  static String get scanDetails => t('scanDetails');
  static String get scanManual => t('scanManual');
  static String get errNoKey => t('errNoKey');
  static String get errNoKeyBody => t('errNoKeyBody');
  static String get errInvalidKey => t('errInvalidKey');
  static String get errInvalidKeyBody => t('errInvalidKeyBody');
  static String get errNetwork => t('errNetwork');
  static String get errNetworkBody => t('errNetworkBody');
  static String get errTimeout => t('errTimeout');
  static String get errTimeoutBody => t('errTimeoutBody');
  static String get errQuota => t('errQuota');
  static String get errQuotaBody => t('errQuotaBody');
  static String get errModel => t('errModel');
  static String get errModelBody => t('errModelBody');
  static String get errEmpty => t('errEmpty');
  static String get errEmptyBody => t('errEmptyBody');
  static String get errServer => t('errServer');
  static String get errServerBody => t('errServerBody');
  static String get errBadRequest => t('errBadRequest');
  static String get errBadRequestBody => t('errBadRequestBody');
  static String get groqApiKey => t('groqApiKey');
  static String get groqApiKeyHint => t('groqApiKeyHint');
  static String get errOffline => t('errOffline');
  static String get errApiBlocked => t('errApiBlocked');
  static String get errAborted => t('errAborted');
  static String get errKeyChars => t('errKeyChars');
  static String get errKeyCharsBody => t('errKeyCharsBody');
  static String get testKey => t('testKey');
  static String get testKeyOk => t('testKeyOk');
  static String get testKeyBusy => t('testKeyBusy');
  static String get errUnknown => t('errUnknown');
  static String get errUnknownBody => t('errUnknownBody');
  static String get errBlocked => t('errBlocked');
  static String get errBlockedBody => t('errBlockedBody');
  static String get photoLost => t('photoLost');
  static String get statusLabel => t('statusLabel');
  static String get responseLabel => t('responseLabel');
  static String get openSettings => t('openSettings');
  static String get modelLabel => t('modelLabel');
  static String get addPhoto => t('addPhoto');

  static String get advanced => t('advanced');
  static String get visionModel => t('visionModel');
  static String get visionModelHint => t('visionModelHint');
  static String get visionModelDefault => t('visionModelDefault');

  static String get workoutDetail => t('workoutDetail');
  static String get editWorkout => t('editWorkout');
  static String get deleteWorkout => t('deleteWorkout');
  static String get deleteWorkoutBody => t('deleteWorkoutBody');
  static String get notes => t('notes');
  static String get noNotes => t('noNotes');
  static String get durationLabel => t('durationLabel');
  static String get volumeLabel => t('volumeLabel');
  static String get bestSet => t('bestSet');
  static String get amountLabel => t('amountLabel');
  static String get unitText => t('unitText');
  static String get portionsLabel => t('portionsLabel');
  static String get perUnitNote => t('perUnitNote');
  static String get gramsLabel => t('gramsLabel');
  static String get fillAuto => t('fillAuto');
  static String get lookingUp => t('lookingUp');
  static String get lookupHint => t('lookupHint');
  static String get estimateBadge => t('estimateBadge');
  static String get fromPhone => t('fromPhone');
  static String get per100g => t('per100g');
  static String get myFoods => t('myFoods');
  static String get addToMyFoods => t('addToMyFoods');
  static String get enterGrams => t('enterGrams');
  static String get lookupFailedManual => t('lookupFailedManual');
  static String get removeFromMyFoods => t('removeFromMyFoods');
  static String get lookupEstimateNote => t('lookupEstimateNote');
  static String get myFoodsHint => t('myFoodsHint');
  static String get exerciseExists => t('exerciseExists');
  static String get photoLabel => t('photoLabel');
  static String get photoDefault => t('photoDefault');
  static String get fromGallery => t('fromGallery');
  static String get fromCamera => t('fromCamera');
  static String get removePhoto => t('removePhoto');
  static String get stepsHint => t('stepsHint');
  static String get resetGuide => t('resetGuide');
  static String get equipmentLabelText => t('equipmentLabelText');
  static String get elapsedTime => t('elapsedTime');
  static String get primaryMuscles => t('primaryMuscles');
  static String get secondaryMuscles => t('secondaryMuscles');
  static String get howTo => t('howTo');
  static String get howToNoteEn => t('howToNoteEn');
  static String get noGuide => t('noGuide');
  static String get guideCredit => t('guideCredit');
  static String get yourHistory => t('yourHistory');
  static String get levelLabel => t('levelLabel');
  static String get previousLabel => t('previousLabel');
  static String get rpeLabel => t('rpeLabel');
  static String get exerciseHistory => t('exerciseHistory');
  static String get editExercise => t('editExercise');
  static String get deleteExerciseBody => t('deleteExerciseBody');
  static String get equipment => t('equipment');
  static String get duplicateRoutine => t('duplicateRoutine');
  static String get editRoutine => t('editRoutine');
  static String get noExerciseHistory => t('noExerciseHistory');
  static String get exerciseInUse => t('exerciseInUse');
  static String get setsShort => t('setsShort');
  static String get dateLabel => t('dateLabel');
  static String get addNote => t('addNote');
  static String get saveChanges => t('saveChanges');

  static String get minutesShort => t('minutesShort');

  static const Map<String, String> _en = {
    'appName': 'Mufasa',
    'widgetAddMeal': 'Add meal',
    'widgetStartWorkout': 'Start workout',
    'navHome': 'Home',
    'navFood': 'Food',
    'navGym': 'Gym',
    'navProgress': 'Progress',
    'save': 'Save',
    'cancel': 'Cancel',
    'delete': 'Delete',
    'add': 'Add',
    'done': 'Done',
    'search': 'Search',
    'close': 'Close',
    'retry': 'Try again',
    'kcal': 'kcal',
    'protein': 'Protein',
    'carbs': 'Carbs',
    'fat': 'Fat',
    'grams': 'g',
    'todaySummary': 'Today',
    'caloriesLeft': 'Left',
    'caloriesConsumed': 'Eaten',
    'calorieGoalLabel': 'Goal',
    'lastWorkout': 'Last workout',
    'noWorkoutsYet': 'No workouts logged yet',
    'noMealsToday': 'No meals logged today',
    'foodDiary': 'Food diary',
    'addMeal': 'Add meal',
    'addByCamera': 'Take a photo',
    'addFromGallery': 'Pick from gallery',
    'addEgyptianDish': 'Egyptian dishes',
    'addManual': 'Enter manually',
    'mealName': 'Meal name',
    'unnamedMeal': 'Meal',
    'scanInProgress': 'Analyzing the photo...',
    'scanFailed': 'Could not analyze the image',
    'noApiKeyHint':
        'Add a Gemini API key in Settings to enable photo scanning.',
    'estimateNote': 'These values are an estimate, not a measurement. Edit them if you want.',
    'noMealsYet': 'No meals logged for this day',
    'dailyTotal': 'Daily total',
    'today': 'Today',
    'pickDish': 'Pick a dish',
    'serving': 'Serving',
    'exercises': 'Exercises',
    'routines': 'Routines',
    'history': 'History',
    'addExercise': 'Add exercise',
    'exerciseNameEn': 'Exercise name (English)',
    'exerciseNameAr': 'Exercise name (Arabic)',
    'muscleGroup': 'Muscle group',
    'newRoutine': 'New routine',
    'routineName': 'Routine name',
    'targetSets': 'sets',
    'targetReps': 'reps',
    'startEmptyWorkout': 'Start an empty workout',
    'startThisRoutine': 'Start this routine',
    'activeWorkout': 'Current workout',
    'finishWorkout': 'Finish workout',
    'discardWorkout': 'Discard workout',
    'addSet': '+ Set',
    'addToWorkout': 'Add to workout',
    'setCol': 'Set',
    'kgCol': 'kg',
    'repsCol': 'reps',
    'restTimer': 'Rest timer',
    'restDoneTitle': 'Rest finished',
    'suggestNext': 'Suggested next',
    'repeatMeal': 'Repeat meal',
    'frequentFoods': 'Your frequent foods',
    'streakCalendar': 'Streak calendar',
    'checkInTitle': 'How did last week feel?',
    'weekReview': 'This week',
    'chartEmpty': 'No sessions logged yet',
    'chartNeedsTwo': 'One session logged. The trend starts once there are two.',
    'sessionVolume': 'volume',
    'chartVolume': 'Volume over time',
    'chartE1rm': 'Estimated 1RM over time',
    'recNone': 'No records yet for this exercise',
    'recBestSet': 'Best single set',
    'recMaxVolume': 'Max volume in a session',
    'recMaxReps': 'Max reps',
    'recMaxWeight': 'Max weight',
    'recE1rm': 'Estimated 1RM',
    'recordsTitle': 'Your best on this exercise',
    'tabRecords': 'Records',
    'tabProgress': 'Progress',
    'tabHistory': 'History',
    'tabAbout': 'About',
    'coachFailed': 'Could not get the note. Try again later.',
    'coachNeedsKey': 'Add a Gemini key in Settings to get the note',
    'coachGet': 'Get the weekly note',
    'coachNote': 'Weekly coach note',
    'cm': 'cm',
    'noPhotosYet': 'No photos yet',
    'thigh': 'Thigh',
    'arm': 'Arm',
    'chest': 'Chest',
    'waist': 'Waist',
    'addMeasurement': 'Add measurement',
    'measurementsHint': 'Waist, chest, arm, thigh in cm',
    'measurements': 'Measurements',
    'progressPhotosHint': 'Same pose, same light, once a week',
    'progressPhotos': 'Progress photos',
    'exerciseTrend': 'Exercise trend',
    'trendEst1rm': 'estimated 1RM',
    'trendPr': 'best set',
    'trendNewPr': 'New best',
    'trendNoData': 'No sets logged yet for this exercise',
    'weekDaysLogged': 'days logged',
    'weekAvgCalories': 'avg kcal',
    'weekAvgProtein': 'avg protein',
    'weekWorkouts': 'workouts',
    'weekWeightChange': 'weight change',
    'checkInEasy': 'Easy',
    'checkInRight': 'Right',
    'checkInHard': 'Hard',
    'checkInDone': 'Saved. Next week is adjusted.',
    'foodLoggedLegend': 'Food logged',
    'workoutLegend': 'Workout',
    'weekdaysShort': 'S S M T W T F',
    'frequentFoodsHint': 'Tap one to log it again',
    'repeatMealDone': 'Added again',
    'undo': 'Undo',
    'restDoneBody': 'Time for the next set',
    'restChannel': 'Rest timer',
    'start': 'Start',
    'stop': 'Stop',
    'restDone': 'Rest is over',
    'noExercisesInWorkout': 'Add exercises to the current workout',
    'emptyHistory': 'No workouts yet. Start your first one!',
    'workoutOngoing': 'Workout in progress',
    'caloriesLast7Days': 'Calories, last 7 days',
    'volumeLast8Weeks': 'Training volume, last 8 weeks (kg)',
    'workoutsCount': 'Workouts logged',
    'mealsCount': 'Meals logged',
    'noDataYet': 'Not enough data yet',
    'settings': 'Settings',
    'dailyGoals': 'Daily goals',
    'calorieGoal': 'Calorie goal',
    'proteinGoal': 'Protein goal (g)',
    'carbsGoal': 'Carbs goal (g)',
    'fatGoal': 'Fat goal (g)',
    'geminiApiKey': 'Gemini API key',
    'geminiApiKeyHint':
        'Free from Google AI Studio. Stored on this phone only.',
    'about': 'About',
    'elapsedTime': 'Workout time',
    'primaryMuscles': 'Main muscles',
    'secondaryMuscles': 'Also works',
    'howTo': 'How to do it',
    'howToNoteEn': 'Steps are in English',
    'noGuide': 'No guide for this exercise yet',
    'guideCredit': 'Exercise photos and instructions: free-exercise-db (public domain, Unlicense), github.com/yuhonas/free-exercise-db.',
    'yourHistory': 'Your history',
    'levelLabel': 'Level',
    'exerciseExists': 'An exercise with this name already exists',
    'photoLabel': 'Photo',
    'photoDefault': 'Default photo',
    'fromGallery': 'Gallery',
    'fromCamera': 'Camera',
    'removePhoto': 'Remove photo',
    'stepsHint': 'One step per line',
    'resetGuide': 'Reset photo, muscles and steps to default',
    'equipmentLabelText': 'Equipment',
    'gramsLabel': 'Amount (g)',
    'fillAuto': 'Fill automatically',
    'lookingUp': 'Looking it up…',
    'lookupHint': 'Type the food, the amount and the unit, then tap "Fill automatically". You can edit every value before saving.',
    'estimateBadge': 'Estimate',
    'fromPhone': 'Saved on your phone',
    'per100g': 'per 100 g',
    'myFoods': 'My foods',
    'addToMyFoods': 'Add to my foods',
    'enterGrams': 'Enter the amount first',
    'lookupFailedManual': 'Could not look it up, so type the values yourself.',
    'removeFromMyFoods': 'Remove from my foods?',
    'lookupEstimateNote':
        'AI estimate, not a measurement. Check it and edit before saving.',
    'myFoodsHint': 'Tap one to reuse it. Long press to remove.',
    'amountLabel': 'Amount',
    'unitText': 'Unit',
    'u_g': 'g',
    'u_piece': 'pcs',
    'u_ml': 'ml',
    'u_cup': 'cup',
    'u_tbsp': 'tbsp',
    'u_tsp': 'tsp',
    'u_slice': 'slice',
    'u_serving': 'serving',
    'portionsLabel': 'Portions',
    'perUnitNote': 'per',
    'aboutBody':
        'Mufasa: food and gym tracking. 100% local, no accounts, no server.',
    'saved': 'Saved',
    'language': 'Language',
    'arabic': 'Arabic',
    'english': 'English',
    'scanTitle': 'Analyzing photo',
    'scanAnalyzing': 'Sending the photo to Gemini and reading the dish...',
    'scanHint':
        'The model estimates portions; you can edit every value before saving.',
    'scanErrorTitle': 'Analysis failed',
    'scanDetails': 'Technical details',
    'scanManual': 'Enter values manually',
    'errNoKey': 'No API key',
    'errNoKeyBody': 'Add your free Gemini key in Settings, then try again.',
    'errInvalidKey': 'The API key was rejected',
    'errInvalidKeyBody': 'Check the key in Settings. It may be wrong, revoked, or from a different project.',
    'errNetwork': 'No connection',
    'errNetworkBody':
        'The phone could not reach Google. Check the internet and try again.',
    'errTimeout': 'The request timed out',
    'errTimeoutBody': 'The network was too slow. Try again, ideally on Wi-Fi.',
    'errQuota': 'Free limit reached',
    'errQuotaBody': 'You hit the free-tier rate limit. Wait a minute and try again, or check your quota in AI Studio.',
    'errModel': 'Model not available',
    'errModelBody': 'The configured model was not found for this key. The app tried the fallback models too.',
    'errEmpty': 'Empty or unreadable answer',
    'errEmptyBody': 'The model answered but not with usable data. Retry, or enter the values manually.',
    'errServer': 'Google\'s server error',
    'errServerBody': 'The service is having trouble. Try again in a moment.',
    'errBadRequest': 'The request was rejected',
    'errBadRequestBody':
        'The service refused the request. The details below show why.',
    'groqApiKey': 'Second provider key (optional)',
    'groqApiKeyHint': 'A free Groq key from console.groq.com. With it here, a lookup tries Groq first and falls back to Gemini, so one provider being down or slow does not stop you.',
    'errOffline': 'The phone has no internet',
    'errApiBlocked': 'Google does not answer on this connection',
    'errAborted': 'The connection to Google was cut mid-request',
    'errKeyChars': 'The API key has a hidden character',
    'errKeyCharsBody': 'A pasted key often carries a line break or a space. Paste it again on its own, with nothing before or after it.',
    'testKey': 'Test the key',
    'testKeyOk': 'The key works.',
    'testKeyBusy': 'Checking the key...',
    'errUnknown': 'Something went wrong',
    'errUnknownBody': 'The details below show the exact error.',
    'errBlocked': 'The answer was blocked',
    'errBlockedBody': 'The model refused to describe this photo. Try a clearer photo of the food.',
    'photoLost': 'The camera closed before the photo was saved. Try again.',
    'statusLabel': 'Status',
    'responseLabel': 'Response',
    'openSettings': 'Open Settings',
    'modelLabel': 'Model',
    'addPhoto': 'Add photo',
    'advanced': 'Advanced',
    'visionModel': 'Vision model',
    'visionModelHint':
        'Comma-separated model names. Leave empty to use the built-in list.',
    'visionModelDefault': 'Built-in list',
    'workoutDetail': 'Workout details',
    'editWorkout': 'Edit',
    'deleteWorkout': 'Delete workout',
    'deleteWorkoutBody': 'This workout will be deleted permanently.',
    'notes': 'Notes',
    'noNotes': 'No notes',
    'durationLabel': 'Duration',
    'volumeLabel': 'Volume',
    'bestSet': 'Best set',
    'previousLabel': 'Previous',
    'rpeLabel': 'RPE',
    'exerciseHistory': 'Exercise history',
    'editExercise': 'Edit exercise',
    'deleteExerciseBody': 'Delete this exercise?',
    'equipment': 'Equipment',
    'duplicateRoutine': 'Duplicate',
    'editRoutine': 'Edit routine',
    'noExerciseHistory': 'No history yet for this exercise',
    'exerciseInUse': 'This exercise is used in a routine or a workout, so it can\'t be deleted.',
    'setsShort': 'sets',
    'dateLabel': 'Date',
    'addNote': 'Add note',
    'saveChanges': 'Save changes',
    'minutesShort': 'min',
    'supersetLabel': 'Superset',
    'linkSuperset': 'Link with next (superset)',
    'unlinkSuperset': 'Unlink superset',
    'repeatLast': 'Repeat last workout',
    'weeklyMuscleSets': 'Sets per muscle, last 7 days',
    'restDayGoal': 'Rest-day calorie goal',
    'trainingDaysLabel': 'Training days',
    'bodyWeight': 'Body weight',
    'logWeight': 'Log weight',
    'weightKgLabel': 'Weight (kg)',
    'noWeightYet': 'No weight logged yet',
    'deloadTitle': 'Deload week?',
    'deloadBody': 'You trained {n} weeks in a row. Think about a lighter week.',
    'dismiss': 'Dismiss',
    'trainingDayTag': 'Training day',
    'restDayTag': 'Rest day',
    'trainingGoalNote': 'The goal above applies on training days.',
    'wd1': 'Mon',
    'wd2': 'Tue',
    'wd3': 'Wed',
    'wd4': 'Thu',
    'wd5': 'Fri',
    'wd6': 'Sat',
    'wd7': 'Sun',
    'lastDays': 'Last 14 days',
    'routineMenuGuide': 'How to do it',
    'routineNoExercises': 'No exercises yet. Add the first one.',
    'routineExercisesCount': 'Exercises ({n})',
    'routineDragHint': 'Hold the handle to reorder',
    'addByBarcode': 'Scan a barcode',
    'barcodeTitle': 'Scan a barcode',
    'barcodeHint': 'Point the camera at the barcode on the pack',
    'barcodeSearching': 'Looking it up...',
    'barcodeNotFoundTitle': 'Not in the database',
    'barcodeNotFoundBody': 'Barcode {code} is not on Open Food Facts yet. You can type the numbers from the pack.',
    'barcodeErrorTitle': 'Could not look it up',
    'barcodeNoNet':
        'No connection. A barcode needs the internet the first time.',
    'barcodeServer': 'The food database did not answer. Try again in a moment.',
    'barcodeNoCamera':
        'The camera is not available here. You can type the numbers instead.',
    'barcodeTypeIt': 'Type the numbers myself',
    'barcodeScanAgain': 'Scan again',
    'barcodeFoundFrom': 'From the pack, per 100 g. Check it against the label.',
    'adaptiveTitle': 'Auto calories',
    'adaptiveToggle': 'Adjust my calories every week',
    'adaptiveToggleHint':
        'It watches your weight and what you eat, then moves the goal for you.',
    'adaptiveGoalMode': 'What I want',
    'adaptiveLose': 'Lose weight',
    'adaptiveKeep': 'Keep my weight',
    'adaptiveGain': 'Gain weight',
    'adaptivePace': 'How fast',
    'adaptivePaceGentle': 'Gentle',
    'adaptivePaceSteady': 'Steady',
    'adaptivePaceFast': 'Fast',
    'adaptivePaceKg': 'About {x} kg a week',
    'adaptiveComputedGoals': 'Worked-out goal',
    'adaptiveNotReadyGoals':
        'Your own goal is still in use. Log a bit more and it switches over.',
    'adaptiveLocked': 'Worked out for you. Switch it off to type your own.',
    'adaptiveBurn': 'Your daily burn',
    'adaptiveBurnShort': 'Burn about {x} kcal a day',
    'adaptivePerDay': 'kcal a day',
    'adaptiveFrom': 'From {d} days of meals and your weight trend',
    'adaptiveGoalToday': 'Goal today',
    'adaptiveRateLose': 'About {x} kg down a week',
    'adaptiveRateGain': 'About {x} kg up a week',
    'adaptiveRateKeep': 'Holding your weight',
    'adaptiveUpdated': 'Weekly, last {d} {m}',
    'ofGoal': 'of {x} kcal',
    'adaptiveHow': 'How is this worked out?',
    'adaptiveHowBody': 'Your body burns a set amount of energy every day. The app takes what you ate over the last three weeks and how your weight moved in the same time. If your weight went down while you ate X, you burned more than X. From that it works out your burn, then sets a goal for the change you picked. Days under 600 kcal count as not logged. It updates once a week and moves the goal slowly, at most 200 kcal at a time, so you can see whether it is working.',
    'adaptiveNeedTitle': 'Needs a little more data',
    'adaptiveNeedIntake': 'Log your food on {n} days (you have {d})',
    'adaptiveNeedWeight': 'Log your weight twice, {n} days apart',
    'adaptiveManualStill': 'Your own goal stays in use until then.',
    'adaptiveConfLow': 'Rough estimate',
    'adaptiveConfMedium': 'Good estimate',
    'adaptiveConfHigh': 'Strong estimate',
    'adaptiveAutoTag': 'auto',
    'm1': 'Jan',
    'm2': 'Feb',
    'm3': 'Mar',
    'm4': 'Apr',
    'm5': 'May',
    'm6': 'Jun',
    'm7': 'Jul',
    'm8': 'Aug',
    'm9': 'Sep',
    'm10': 'Oct',
    'm11': 'Nov',
    'm12': 'Dec',
  };

  static const Map<String, String> _ar = {
    'appName': 'موفاسا',
    'widgetAddMeal': 'أكلة جديدة',
    'widgetStartWorkout': 'ابدأ تمرين',
    'navHome': 'الرئيسية',
    'navFood': 'الأكل',
    'navGym': 'الجيم',
    'navProgress': 'التقدم',
    'save': 'حفظ',
    'cancel': 'إلغاء',
    'delete': 'حذف',
    'add': 'إضافة',
    'done': 'تم',
    'search': 'بحث',
    'close': 'إغلاق',
    'retry': 'حاول تاني',
    'kcal': 'سعرات',
    'protein': 'بروتين',
    'carbs': 'كارب',
    'fat': 'دهون',
    'grams': 'جم',
    'todaySummary': 'ملخص النهاردة',
    'caloriesLeft': 'متبقي',
    'caloriesConsumed': 'اتاكل',
    'calorieGoalLabel': 'الهدف',
    'lastWorkout': 'آخر تمرين',
    'noWorkoutsYet': 'لسه مفيش تمارين مسجلة',
    'noMealsToday': 'لسه مفيش أكل النهاردة',
    'foodDiary': 'سجل الأكل',
    'addMeal': 'إضافة أكلة',
    'addByCamera': 'تصوير بالكاميرا',
    'addFromGallery': 'صورة من المعرض',
    'addEgyptianDish': 'من الأكلات المصرية',
    'addManual': 'كتابة يدوية',
    'mealName': 'اسم الأكلة',
    'unnamedMeal': 'أكلة',
    'scanInProgress': 'بنحلل الصورة...',
    'scanFailed': 'فشل تحليل الصورة',
    'noApiKeyHint': 'ضيف مفتاح Gemini من الإعدادات علشان تقدير الصور يشتغل.',
    'estimateNote': 'القيم دي تقدير مش قياس، عدّلها لو عايز.',
    'noMealsYet': 'مفيش أكلات مسجلة في اليوم ده',
    'dailyTotal': 'إجمالي اليوم',
    'today': 'النهاردة',
    'pickDish': 'اختار أكلة',
    'serving': 'الحصة',
    'exercises': 'التمارين',
    'routines': 'الروتينات',
    'history': 'السجل',
    'addExercise': 'إضافة تمرين',
    'exerciseNameEn': 'Exercise name (English)',
    'exerciseNameAr': 'اسم التمرين بالعربي',
    'muscleGroup': 'المجموعة العضلية',
    'newRoutine': 'روتين جديد',
    'routineName': 'اسم الروتين',
    'targetSets': 'سيتات',
    'targetReps': 'تكرارات',
    'startEmptyWorkout': 'ابدأ تمرين فاضي',
    'startThisRoutine': 'ابدأ الروتين ده',
    'activeWorkout': 'التمرين الحالي',
    'finishWorkout': 'إنهاء التمرين',
    'discardWorkout': 'إلغاء التمرين',
    'addSet': '+ سيت',
    'addToWorkout': 'ضيف للتمرين',
    'setCol': 'سيت',
    'kgCol': 'كجم',
    'repsCol': 'عدد',
    'restTimer': 'عداد الراحة',
    'restDoneTitle': 'خلصت الراحة',
    'suggestNext': 'الاقتراح',
    'repeatMeal': 'كرّر الأكلة',
    'frequentFoods': 'أكلك المتكرر',
    'streakCalendar': 'تقويم الالتزام',
    'checkInTitle': 'الأسبوع اللي فات كان عامل إيه؟',
    'weekReview': 'الأسبوع ده',
    'chartEmpty': 'لسه مفيش تمرينات مسجلة',
    'chartNeedsTwo': 'فيه تمرينة واحدة مسجلة. التطور بيبان بعد التانية.',
    'sessionVolume': 'حجم',
    'chartVolume': 'تطور الحجم',
    'chartE1rm': 'تطور أقصى وزن تقديري',
    'recNone': 'لسه مفيش أرقام للتمرين ده',
    'recBestSet': 'أفضل سيت',
    'recMaxVolume': 'أعلى حجم في تمرينة',
    'recMaxReps': 'أعلى عدد',
    'recMaxWeight': 'أعلى وزن',
    'recE1rm': 'أقصى وزن تقديري',
    'recordsTitle': 'أفضل أرقامك في التمرين',
    'tabRecords': 'الأرقام',
    'tabProgress': 'التقدم',
    'tabHistory': 'السجل',
    'tabAbout': 'عن التمرين',
    'coachFailed': 'مقدرتش أجيب الملاحظة، جرب تاني بعدين',
    'coachNeedsKey': 'ضيف مفتاح Gemini من الإعدادات',
    'coachGet': 'هات ملاحظة الأسبوع',
    'coachNote': 'ملاحظة المدرب الأسبوعية',
    'cm': 'سم',
    'noPhotosYet': 'لسه مفيش صور',
    'thigh': 'الفخذ',
    'arm': 'الذراع',
    'chest': 'الصدر',
    'waist': 'الوسط',
    'addMeasurement': 'ضيف قياس',
    'measurementsHint': 'الوسط، الصدر، الذراع، الفخذ بالسنتيمتر',
    'measurements': 'القياسات',
    'progressPhotosHint': 'نفس الوضع ونفس النور، مرة في الأسبوع',
    'progressPhotos': 'صور التقدم',
    'exerciseTrend': 'تطور التمرين',
    'trendEst1rm': 'أقصى وزن تقديري',
    'trendPr': 'أفضل سيت',
    'trendNewPr': 'أفضل رقم جديد',
    'trendNoData': 'لسه مفيش سيتات مسجلة للتمرين ده',
    'weekDaysLogged': 'أيام مسجلة',
    'weekAvgCalories': 'متوسط السعرات',
    'weekAvgProtein': 'متوسط البروتين',
    'weekWorkouts': 'تمارين',
    'weekWeightChange': 'تغير الوزن',
    'checkInEasy': 'سهل',
    'checkInRight': 'تمام',
    'checkInHard': 'صعب',
    'checkInDone': 'اتحفظ، وعدّلت هدف الأسبوع الجاي.',
    'foodLoggedLegend': 'أكل مسجل',
    'workoutLegend': 'تمرين',
    'weekdaysShort': 'س ح ن ث ر خ ج',
    'frequentFoodsHint': 'دوس على أي واحد لتسجيله تاني',
    'repeatMealDone': 'اتضافت تاني',
    'undo': 'تراجع',
    'restDoneBody': 'وقت المجموعة الجديدة',
    'restChannel': 'مؤقت الراحة',
    'start': 'ابدأ',
    'stop': 'وقف',
    'restDone': 'خلصت الراحة',
    'noExercisesInWorkout': 'ضيف تمارين للتمرين الحالي',
    'emptyHistory': 'لسه مفيش تمارين. ابدأ أول تمرين!',
    'workoutOngoing': 'تمرين شغال',
    'caloriesLast7Days': 'السعرات آخر ٧ أيام',
    'volumeLast8Weeks': 'حجم التمرين آخر ٨ أسابيع (كجم)',
    'workoutsCount': 'تمرينة مسجلة',
    'mealsCount': 'أكلة مسجلة',
    'noDataYet': 'مفيش بيانات كفاية لسه',
    'settings': 'الإعدادات',
    'dailyGoals': 'الأهداف اليومية',
    'calorieGoal': 'هدف السعرات',
    'proteinGoal': 'هدف البروتين (جم)',
    'carbsGoal': 'هدف الكارب (جم)',
    'fatGoal': 'هدف الدهون (جم)',
    'geminiApiKey': 'مفتاح Gemini API',
    'geminiApiKeyHint': 'مجاني من Google AI Studio. بيتحفظ على موبايلك بس.',
    'about': 'عن التطبيق',
    'elapsedTime': 'وقت التمرين',
    'primaryMuscles': 'العضلات الأساسية',
    'secondaryMuscles': 'بتشتغل كمان',
    'howTo': 'إزاي تعمله',
    'howToNoteEn': 'الشرح بالإنجليزي',
    'noGuide': 'لسه مفيش شرح للتمرين ده',
    'guideCredit': 'صور وشرح التمارين: free-exercise-db (ملكية عامة، Unlicense)، github.com/yuhonas/free-exercise-db.',
    'yourHistory': 'تاريخك',
    'levelLabel': 'المستوى',
    'exerciseExists': 'فيه تمرين بنفس الاسم ده',
    'photoLabel': 'الصورة',
    'photoDefault': 'الصورة الافتراضية',
    'fromGallery': 'المعرض',
    'fromCamera': 'الكاميرا',
    'removePhoto': 'شيل الصورة',
    'stepsHint': 'خطوة في كل سطر',
    'resetGuide': 'رجّع الصورة والعضلات والخطوات للافتراضي',
    'equipmentLabelText': 'الأداة',
    'gramsLabel': 'الكمية (جم)',
    'fillAuto': 'املا تلقائي',
    'lookingUp': 'بدوّر…',
    'lookupHint': 'اكتب الأكلة والكمية والوحدة وبعدين دوس "املا تلقائي". تقدر تعدّل أي قيمة قبل الحفظ.',
    'estimateBadge': 'تقدير',
    'fromPhone': 'محفوظ على تليفونك',
    'per100g': 'لكل ١٠٠ جم',
    'myFoods': 'أكلاتي',
    'addToMyFoods': 'ضيفه لأكلاتي',
    'enterGrams': 'اكتب الكمية الأول',
    'lookupFailedManual': 'معرفتش أجيبه، اكتب القيم بنفسك.',
    'removeFromMyFoods': 'تشيله من أكلاتي؟',
    'lookupEstimateNote':
        'تقدير من الذكاء الاصطناعي مش قياس. راجعه وعدّله قبل الحفظ.',
    'myFoodsHint': 'دوس على واحدة تستخدمها تاني. دوسة طويلة تشيلها.',
    'amountLabel': 'الكمية',
    'unitText': 'الوحدة',
    'u_g': 'جم',
    'u_piece': 'عدد',
    'u_ml': 'مل',
    'u_cup': 'كوب',
    'u_tbsp': 'معلقة كبيرة',
    'u_tsp': 'معلقة صغيرة',
    'u_slice': 'شريحة',
    'u_serving': 'وجبة',
    'portionsLabel': 'عدد الحصص',
    'perUnitNote': 'لكل',
    'aboutBody':
        'موفاسا: متابعة الأكل والجيم. محلي ١٠٠٪، من غير حسابات ولا سيرفر.',
    'saved': 'اتحفظ',
    'language': 'اللغة',
    'arabic': 'العربي',
    'english': 'English',
    'scanTitle': 'تحليل الصورة',
    'scanAnalyzing': 'بنبعت الصورة لـ Gemini وبنقرا الأكلة...',
    'scanHint': 'الموديل بيقدّر الحصة، وتقدر تعدّل أي قيمة قبل الحفظ.',
    'scanErrorTitle': 'التحليل فشل',
    'scanDetails': 'تفاصيل تقنية',
    'scanManual': 'اكتب القيم بنفسك',
    'errNoKey': 'مفيش مفتاح API',
    'errNoKeyBody': 'ضيف مفتاح Gemini المجاني من الإعدادات وبعدين جرب تاني.',
    'errInvalidKey': 'المفتاح مرفوض',
    'errInvalidKeyBody':
        'راجع المفتاح في الإعدادات. ممكن يكون غلط أو ملغي أو من مشروع تاني.',
    'errNetwork': 'مفيش اتصال',
    'errNetworkBody': 'الموبايل مقدرش يوصل لجوجل. راجع النت وجرب تاني.',
    'errTimeout': 'الطلب خد وقت أطول من اللازم',
    'errTimeoutBody': 'النت كان بطيء. جرب تاني، الأفضل على واي فاي.',
    'errQuota': 'خلص حد الاستخدام المجاني',
    'errQuotaBody': 'وصلت لحد الاستخدام المجاني. استنى دقيقة وجرب تاني، أو راجع الحصة في AI Studio.',
    'errModel': 'الموديل مش متاح',
    'errModelBody': 'الموديل المحدد مش موجود للمفتاح ده. التطبيق جرب الموديلات البديلة كمان.',
    'errEmpty': 'إجابة فاضية أو مش مفهومة',
    'errEmptyBody':
        'الموديل رد بس ببيانات مش صالحة. جرب تاني أو اكتب القيم بنفسك.',
    'errServer': 'خطأ من سيرفر جوجل',
    'errServerBody': 'الخدمة فيها مشكلة. جرب تاني بعد شوية.',
    'errBadRequest': 'الطلب اترفض',
    'errBadRequestBody': 'الخدمة رفضت الطلب. التفاصيل تحت بتوضح السبب.',
    'groqApiKey': 'مفتاح مزود تاني (اختياري)',
    'groqApiKeyHint': 'مفتاح مجاني من Groq على console.groq.com. لو موجود، البحث بيجربه الأول وبعدين جيميني، فلو واحد منهم وقع أو بطيء التاني بيكمل.',
    'errOffline': 'الموبايل مش متصل بالنت',
    'errApiBlocked': 'جوجل مش بيرد على الاتصال ده',
    'errAborted': 'الاتصال بجوجل اتقطع في النص',
    'errKeyChars': 'المفتاح فيه حرف مخفي',
    'errKeyCharsBody': 'المفتاح لما بيتلزق كتير بياخد معاه سطر جديد أو مسافة. الزقه تاني لوحده من غير أي حاجة قبله أو بعده.',
    'testKey': 'جرّب المفتاح',
    'testKeyOk': 'المفتاح شغال.',
    'testKeyBusy': 'بجرّب المفتاح...',
    'errUnknown': 'حصل خطأ',
    'errUnknownBody': 'التفاصيل تحت بتوضح الخطأ بالظبط.',
    'errBlocked': 'الإجابة اتحجبت',
    'errBlockedBody': 'الموديل رفض يوصف الصورة. جرب صورة أوضح للأكل.',
    'photoLost': 'الكاميرا اتقفلت قبل ما الصورة تتحفظ. جرب تاني.',
    'statusLabel': 'الحالة',
    'responseLabel': 'الرد',
    'openSettings': 'افتح الإعدادات',
    'modelLabel': 'الموديل',
    'addPhoto': 'إضافة صورة',
    'advanced': 'متقدم',
    'visionModel': 'موديل الرؤية',
    'visionModelHint': 'أسماء الموديلات مفصولة بفاصلة. سيبها فاضية لاستخدام القائمة الافتراضية.',
    'visionModelDefault': 'القائمة الافتراضية',
    'workoutDetail': 'تفاصيل التمرين',
    'editWorkout': 'تعديل',
    'deleteWorkout': 'حذف التمرين',
    'deleteWorkoutBody': 'التمرين ده هيتحذف نهائي.',
    'notes': 'ملاحظات',
    'noNotes': 'مفيش ملاحظات',
    'durationLabel': 'المدة',
    'volumeLabel': 'الحجم',
    'bestSet': 'أفضل سيت',
    'previousLabel': 'آخر مرة',
    'rpeLabel': 'RPE',
    'exerciseHistory': 'سجل التمرين',
    'editExercise': 'تعديل التمرين',
    'deleteExerciseBody': 'تحذف التمرين ده؟',
    'equipment': 'الأداة',
    'duplicateRoutine': 'نسخة تانية',
    'editRoutine': 'تعديل الروتين',
    'noExerciseHistory': 'مفيش سجل للتمرين ده لسه',
    'exerciseInUse': 'التمرين ده مستخدم في روتين أو تمرين، مش هينفع يتحذف.',
    'setsShort': 'سيت',
    'dateLabel': 'التاريخ',
    'addNote': 'ضيف ملاحظة',
    'saveChanges': 'حفظ التعديلات',
    'minutesShort': 'دقيقة',
    'supersetLabel': 'سوبر سيت',
    'linkSuperset': 'اربطه مع اللي بعده (سوبر سيت)',
    'unlinkSuperset': 'فك السوبر سيت',
    'repeatLast': 'كرر آخر تمرين',
    'weeklyMuscleSets': 'عدد السيتات لكل عضلة، آخر ٧ أيام',
    'restDayGoal': 'سعرات يوم الراحة',
    'trainingDaysLabel': 'أيام التمرين',
    'bodyWeight': 'وزن الجسم',
    'logWeight': 'سجل الوزن',
    'weightKgLabel': 'الوزن (كجم)',
    'noWeightYet': 'لسه مسجلتش وزن',
    'deloadTitle': 'أسبوع تخفيف؟',
    'deloadBody': 'اتمرنت {n} أسابيع ورا بعض. فكر في أسبوع أخف.',
    'dismiss': 'تجاهل',
    'trainingDayTag': 'يوم تمرين',
    'restDayTag': 'يوم راحة',
    'trainingGoalNote': 'الهدف اللي فوق بيتطبق في أيام التمرين.',
    'wd1': 'الاتنين',
    'wd2': 'التلات',
    'wd3': 'الأربع',
    'wd4': 'الخميس',
    'wd5': 'الجمعة',
    'wd6': 'السبت',
    'wd7': 'الأحد',
    'lastDays': 'آخر ١٤ يوم',
    'routineMenuGuide': 'طريقة الأداء',
    'routineNoExercises': 'لسه مفيش تمارين. ضيف أول تمرين.',
    'routineExercisesCount': 'التمارين ({n})',
    'routineDragHint': 'امسك المقبض لتغيير الترتيب',
    'addByBarcode': 'امسح باركود',
    'barcodeTitle': 'امسح الباركود',
    'barcodeHint': 'وجّه الكاميرا على الباركود اللي على العلبة',
    'barcodeSearching': 'بيدور عليه...',
    'barcodeNotFoundTitle': 'المنتج مش موجود',
    'barcodeNotFoundBody': 'الباركود {code} لسه مش موجود في Open Food Facts. تقدر تكتب الأرقام من على العلبة.',
    'barcodeErrorTitle': 'معرفناش نجيبه',
    'barcodeNoNet': 'مفيش نت. الباركود محتاج نت أول مرة.',
    'barcodeServer': 'قاعدة بيانات الأكل مردتش. جرب تاني بعد شوية.',
    'barcodeNoCamera': 'الكاميرا مش متاحة هنا. تقدر تكتب الأرقام بنفسك.',
    'barcodeTypeIt': 'أكتب الأرقام بنفسي',
    'barcodeScanAgain': 'امسح تاني',
    'barcodeFoundFrom': 'من العلبة، لكل ١٠٠ جم. راجعه على العلبة.',
    'adaptiveTitle': 'السعرات التلقائية',
    'adaptiveToggle': 'ظبط السعرات كل أسبوع',
    'adaptiveToggleHint': 'بيتابع وزنك وأكلك ويعدل الهدف لوحده.',
    'adaptiveGoalMode': 'أنا عايز إيه',
    'adaptiveLose': 'أخس',
    'adaptiveKeep': 'أثبت وزني',
    'adaptiveGain': 'أزيد',
    'adaptivePace': 'بسرعة قد إيه',
    'adaptivePaceGentle': 'هادي',
    'adaptivePaceSteady': 'متوسط',
    'adaptivePaceFast': 'سريع',
    'adaptivePaceKg': 'حوالي {x} كجم في الأسبوع',
    'adaptiveComputedGoals': 'الهدف المحسوب',
    'adaptiveNotReadyGoals':
        'هدفك اللي كتبته لسه شغال. سجل شوية كمان وهو هيتبدل لوحده.',
    'adaptiveLocked': 'الرقم ده محسوب لك. اقفل المفتاح لو عايز تكتبه بنفسك.',
    'adaptiveBurn': 'حرقك اليومي',
    'adaptiveBurnShort': 'حرقك حوالي {x} سعرة في اليوم',
    'adaptivePerDay': 'سعرة في اليوم',
    'adaptiveFrom': 'محسوبة من أكل {d} يوم وتريند وزنك',
    'adaptiveGoalToday': 'هدف النهاردة',
    'adaptiveRateLose': 'بتخس حوالي {x} كجم في الأسبوع',
    'adaptiveRateGain': 'بتزيد حوالي {x} كجم في الأسبوع',
    'adaptiveRateKeep': 'وزنك ثابت',
    'adaptiveUpdated': 'كل أسبوع، آخر تحديث {d} {m}',
    'ofGoal': 'من {x} سعرة',
    'adaptiveHow': 'إزاي بنحسبها؟',
    'adaptiveHowBody': 'جسمك بيحرق كمية طاقة ثابتة كل يوم. التطبيق بياخد اللي أكلته في آخر تلات أسابيع ووزنك اتحرك إزاي في نفس الفترة. لو وزنك نزل وإنت بتاكل كذا سعرة، يبقى جسمك بيحرق أكتر من كده. ومن هنا بيحسب حرقك ويحدد هدف على حسب اللي إنت عايزه. الأيام اللي فيها أقل من ٦٠٠ سعرة بنعتبرها مش مسجلة. الحساب بيتحدث مرة في الأسبوع وبيحرك الهدف بهدوء، ٢٠٠ سعرة كتير في المرة، علشان تشوف النتيجة.',
    'adaptiveNeedTitle': 'محتاج شوية بيانات كمان',
    'adaptiveNeedIntake': 'سجل أكلك {n} يوم على الأقل (عندك {d})',
    'adaptiveNeedWeight': 'سجل وزنك مرتين بفارق {n} يوم على الأقل',
    'adaptiveManualStill': 'هدفك اللي كتبته شغال لحد ما البيانات تكفي.',
    'adaptiveConfLow': 'تقدير مبدئي',
    'adaptiveConfMedium': 'تقدير كويس',
    'adaptiveConfHigh': 'تقدير قوي',
    'adaptiveAutoTag': 'تلقائي',
    'm1': 'يناير',
    'm2': 'فبراير',
    'm3': 'مارس',
    'm4': 'أبريل',
    'm5': 'مايو',
    'm6': 'يونيو',
    'm7': 'يوليو',
    'm8': 'أغسطس',
    'm9': 'سبتمبر',
    'm10': 'أكتوبر',
    'm11': 'نوفمبر',
    'm12': 'ديسمبر',
  };

  /// Shift-mode strings, kept together so the big tables stay untouched.
  static const Map<String, String> _extraEn = {
    'planTitle': 'Shift & meals',
    'planCardHint': 'Your wake, meals and sleep, built from the day\'s shift',
    'planPickShift': 'Shift for this day',
    'planMorning': 'Morning',
    'planEvening': 'Evening',
    'planNight': 'Night',
    'planOff': 'Day off',
    'planNoShift': 'No shift picked yet for this day',
    'planWake': 'Wake',
    'planSleep': 'Sleep',
    'planShiftStart': 'Shift starts',
    'planShiftEnd': 'Shift ends',
    'planMain': 'Main meal, before the shift',
    'planSnack': 'Protein snack, mid-shift',
    'planLight': 'Small meal, after the shift',
    'planMainOff': 'Main meal',
    'planSnackOff': 'Snack',
    'planLightOff': 'Small meal',
    'planCaffeine': 'Last caffeine',
    'planCaffeineNote': 'Caffeine stops 6 hours before sleep',
    'planSleepNote': 'Nothing large within 2 hours of sleep',
    'planTarget': 'Today\'s target',
    'planTargetHint': 'The app\'s own estimate for this day',
    'planShiftBonus': 'Shift day: {p}% on top',
    'planFree': 'Left for what you add',
    'planPlanned': 'Planned',
    'planSwap': 'Swap',
    'planAlternatives': 'Same slot, same calories and protein',
    'planResetSwap': 'Back to the app\'s pick',
    'planFromLog': 'Built from the meals you logged',
    'planSources': 'Calories and macros per 100 g from USDA Food Data Central',
    'planDayStarts': 'Your day starts at {t}',
    'planNextDay': '{t} next day',
    'planShiftTimes': 'Shift times',
    'planWakeLead': 'Wake before the shift',
    'planSleepAfter': 'Sleep after the shift ends',
    'planOffWake': 'Day-off wake',
    'planOffSleep': 'Day-off sleep',
    'planShiftEnergy': 'Extra calories on a shift day',
    'planMinutes': '{m} min',
    'shiftSettingsTitle': 'Shift times',
    'shiftSettingsHint': 'Your shifts. A day that uses a shift moves with it: change the start here and every day set to that shift follows.',
    'shiftYourShifts': 'Your shifts',
    'shiftOffDay': 'Day off',
    'homeTitle': 'Home mode',
    'noPhotoForMovement':
        'No photo for this movement yet. The steps below describe it.',
    'homeStart': 'Start this session',
    'homeDoneToday': 'You already trained today',
    'homeRestNote': 'Rest is part of the program',
    'homeNightShift': 'Night shift today: mobility only, no strength session',
    'homeAfterNight': 'You came off a night shift: mobility today',
    'homeNext': 'Next in the rotation',
    'homeBackAfterBreak': 'Back after a break: start with A',
    'homeOnly': 'Home only',
    'homeOnlyHint': 'Bodyweight and furniture only',
    'homeProgramNote': 'Four sessions, no equipment: floor, wall, a chair or the sofa. About 30-40 minutes each.',
    'shiftAdd': 'Add a shift',
    'shiftName': 'Shift name',
    'shiftNew': 'Shift',
    'shiftDelete': 'Delete this shift',
    'shiftDeleted': '{n} deleted. Days that used it are now days off.',
    'shiftDeleteHint': 'Deleting a shift leaves the days that used it as days off; it never changes another day.',
    'shiftSaved': 'Shift times saved',
    'shiftSameStartEnd': 'A shift cannot start and end at the same time.',
    'shiftNoneYet': 'No shifts yet. Add the ones you work.',
    'planShift': 'Shift',
    'planShiftEnergyHint': 'Added on top of the app target on a day with a shift, because you are up and moving.',
    'shiftEdit': 'Edit shift times',
  };

  static const Map<String, String> _extraAr = {
    'planTitle': 'الشيفت والأكل',
    'planCardHint': 'صحيانك وأكلك ونومك، مبنيين على شيفت اليوم',
    'planPickShift': 'شيفت اليوم',
    'planMorning': 'صباحي',
    'planEvening': 'مسائي',
    'planNight': 'ليلي',
    'planOff': 'أوف',
    'planNoShift': 'مفيش شيفت متسجل لليوم ده',
    'planWake': 'تصحى',
    'planSleep': 'تنام',
    'planShiftStart': 'الشيفت يبدأ',
    'planShiftEnd': 'الشيفت يخلص',
    'planMain': 'الوجبة الأساسية قبل الشيفت',
    'planSnack': 'سناك بروتين وسط الشيفت',
    'planLight': 'وجبة خفيفة بعد الشيفت',
    'planMainOff': 'الوجبة الأساسية',
    'planSnackOff': 'سناك',
    'planLightOff': 'وجبة خفيفة',
    'planCaffeine': 'آخر كافيين',
    'planCaffeineNote': 'الكافيين بيقف 6 ساعات قبل النوم',
    'planSleepNote': 'مفيش أكل تقيل في الساعتين اللي قبل النوم',
    'planTarget': 'هدف النهاردة',
    'planTargetHint': 'تقدير التطبيق لليوم ده',
    'planShiftBonus': 'يوم شيفت: {p}% زيادة',
    'planFree': 'فاضي للي تزوده',
    'planPlanned': 'المخطط',
    'planSwap': 'بدّل',
    'planAlternatives': 'نفس الوجبة، نفس السعرات والبروتين',
    'planResetSwap': 'رجّع اختيار التطبيق',
    'planFromLog': 'مبني على الوجبات اللي سجلتها',
    'planSources': 'السعرات والماكروز لكل 100 جم من USDA Food Data Central',
    'planDayStarts': 'يومك يبدأ {t}',
    'planNextDay': '{t} تاني يوم',
    'planShiftTimes': 'مواعيد الشيفت',
    'planWakeLead': 'تصحى قبل الشيفت بـ',
    'planSleepAfter': 'تنام بعد نهاية الشيفت بـ',
    'planOffWake': 'صحيان يوم الأوف',
    'planOffSleep': 'نوم يوم الأوف',
    'planShiftEnergy': 'سعرات زيادة في يوم الشيفت',
    'planMinutes': '{m} دقيقة',
    'shiftSettingsTitle': 'مواعيد الشيفت',
    'shiftSettingsHint': 'الشيفتات بتاعتك. أي يوم عليه شيفت بيتحرك معاه: غيّر البداية هنا وكل يوم متسجل عليه الشيفت ده يتبع نفس المواعيد.',
    'shiftYourShifts': 'شيفتاتك',
    'shiftOffDay': 'يوم الأوف',
    'homeTitle': 'تمرين البيت',
    'noPhotoForMovement': 'مفيش صورة للحركة دي لسه. الخطوات تحت بتشرحها.',
    'homeStart': 'ابدأ التمرينة',
    'homeDoneToday': 'انت تمرنت النهاردة خلاص',
    'homeRestNote': 'الراحة جزء من البرنامج',
    'homeNightShift': 'شيفت ليلي النهاردة: حركة بس، من غير تمرين قوي',
    'homeAfterNight': 'نازل من شيفت ليلي: النهاردة حركة',
    'homeNext': 'اللي بعدها في الترتيب',
    'homeBackAfterBreak': 'راجع بعد انقطاع: ابدأ بـ أ',
    'homeOnly': 'البيت بس',
    'homeOnlyHint': 'وزن الجسم والأثاث بس',
    'homeProgramNote': 'أربع تمرينات من غير أي أجهزة: الأرض والحيطة والكرسي أو الكنبة. حوالي ٣٠-٤٠ دقيقة.',
    'shiftAdd': 'ضيف شيفت',
    'shiftName': 'اسم الشيفت',
    'shiftNew': 'شيفت',
    'shiftDelete': 'امسح الشيفت',
    'shiftDeleted': '{n} اتمسح. الأيام اللي كانت عليه بقت أوف.',
    'shiftDeleteHint':
        'لو مسحت شيفت، الأيام اللي كانت عليه تبقى أوف، ومش بتغيّر أي يوم تاني.',
    'shiftSaved': 'مواعيد الشيفت اتسجلت',
    'shiftSameStartEnd': 'الشيفت ما ينفعش يبدأ ويخلص في نفس الوقت.',
    'shiftNoneYet': 'مفيش شيفتات. ضيف اللي بتشتغله.',
    'planShift': 'شيفت',
    'planShiftEnergyHint':
        'بتتزاد على هدف التطبيق في يوم الشيفت، لأنك واقف ومتحرك.',
    'shiftEdit': 'عدّل مواعيد الشيفت',
  };
}
