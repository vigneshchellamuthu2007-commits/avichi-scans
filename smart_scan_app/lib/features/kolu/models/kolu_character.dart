class KoluCharacter {
  final String id;
  final String nameTamil;
  final String nameEnglish;
  final String titleTamil;
  final String titleEnglish;
  final String emoji;
  final String assetImagePath;
  final String colorHex;

  // Short intro
  final String introTamil;
  final String introEnglish;

  // 1. Who is this character?
  final String whoIsTamil;
  final String whoIsEnglish;

  // 2. Famous story
  final String storyTamil;
  final String storyEnglish;

  // 3. Cultural importance
  final String importanceTamil;
  final String importanceEnglish;

  // 4. Why this character is included in Kolu
  final String whyInKoluTamil;
  final String whyInKoluEnglish;

  // 5. One simple moral / learning
  final String moralTamil;
  final String moralEnglish;

  // Character Speaking dialogue intro
  final String dialogueTamil;
  final String dialogueEnglish;

  // Sample questions for chatbot
  final List<String> sampleQuestionsTamil;
  final List<String> sampleQuestionsEnglish;

  const KoluCharacter({
    required this.id,
    required this.nameTamil,
    required this.nameEnglish,
    required this.titleTamil,
    required this.titleEnglish,
    required this.emoji,
    required this.assetImagePath,
    this.colorHex = '#7A0016',
    required this.introTamil,
    required this.introEnglish,
    required this.whoIsTamil,
    required this.whoIsEnglish,
    required this.storyTamil,
    required this.storyEnglish,
    required this.importanceTamil,
    required this.importanceEnglish,
    required this.whyInKoluTamil,
    required this.whyInKoluEnglish,
    required this.moralTamil,
    required this.moralEnglish,
    required this.dialogueTamil,
    required this.dialogueEnglish,
    this.sampleQuestionsTamil = const [],
    this.sampleQuestionsEnglish = const [],
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'nameTamil': nameTamil,
    'nameEnglish': nameEnglish,
    'titleTamil': titleTamil,
    'titleEnglish': titleEnglish,
    'emoji': emoji,
    'assetImagePath': assetImagePath,
    'introTamil': introTamil,
    'introEnglish': introEnglish,
    'whoIsTamil': whoIsTamil,
    'whoIsEnglish': whoIsEnglish,
    'storyTamil': storyTamil,
    'storyEnglish': storyEnglish,
    'importanceTamil': importanceTamil,
    'importanceEnglish': importanceEnglish,
    'whyInKoluTamil': whyInKoluTamil,
    'whyInKoluEnglish': whyInKoluEnglish,
    'moralTamil': moralTamil,
    'moralEnglish': moralEnglish,
    'dialogueTamil': dialogueTamil,
    'dialogueEnglish': dialogueEnglish,
  };

  factory KoluCharacter.fromJson(Map<String, dynamic> json) => KoluCharacter(
    id: json['id'] ?? '',
    nameTamil: json['nameTamil'] ?? '',
    nameEnglish: json['nameEnglish'] ?? '',
    titleTamil: json['titleTamil'] ?? '',
    titleEnglish: json['titleEnglish'] ?? '',
    emoji: json['emoji'] ?? '🙏',
    assetImagePath: json['assetImagePath'] ?? '',
    colorHex: json['colorHex'] ?? '#7A0016',
    introTamil: json['introTamil'] ?? '',
    introEnglish: json['introEnglish'] ?? '',
    whoIsTamil: json['whoIsTamil'] ?? '',
    whoIsEnglish: json['whoIsEnglish'] ?? '',
    storyTamil: json['storyTamil'] ?? '',
    storyEnglish: json['storyEnglish'] ?? '',
    importanceTamil: json['importanceTamil'] ?? '',
    importanceEnglish: json['importanceEnglish'] ?? '',
    whyInKoluTamil: json['whyInKoluTamil'] ?? '',
    whyInKoluEnglish: json['whyInKoluEnglish'] ?? '',
    moralTamil: json['moralTamil'] ?? '',
    moralEnglish: json['moralEnglish'] ?? '',
    dialogueTamil: json['dialogueTamil'] ?? '',
    dialogueEnglish: json['dialogueEnglish'] ?? '',
  );
}
