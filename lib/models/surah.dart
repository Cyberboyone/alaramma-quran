class Surah {
  final String id;
  final int number;
  final String nameEn;
  final String nameAr;
  final String scholarName;
  final String description;
  final String audioAssetPath;
  final String? scholarPhotoPath;
  Duration duration;

  Surah({
    required this.id,
    required this.number,
    required this.nameEn,
    required this.nameAr,
    required this.audioAssetPath,
    required this.duration,
    this.scholarName = 'Alaramma Usman Birnin Kebbi',
    this.description = 'Full Quran - offline audio recitation.',
    this.scholarPhotoPath = 'assets/images/scholar.jpg',
  });

  String get title => '$number. $nameEn';
  String get arabicLabel => nameAr;
}
