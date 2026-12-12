import '../../core/config.dart';

num _num(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);

class Course {
  const Course({
    required this.id,
    required this.title,
    required this.slug,
    this.shortDescription,
    this.description,
    this.thumbnailUrl,
    this.difficultyLevel,
    this.category,
    this.instructorName,
    this.isFree = false,
    this.price = 0,
    this.offerPrice = 0,
    this.estimatedDurationMinutes,
    this.averageRating,
    this.reviewCount = 0,
    this.enrolledCount = 0,
  });

  final String id, title, slug;
  final String? shortDescription, description, thumbnailUrl;
  final String? difficultyLevel, category, instructorName;
  final bool isFree;
  final num price, offerPrice;
  final int? estimatedDurationMinutes;
  final double? averageRating;
  final int reviewCount, enrolledCount;

  /// Price rule used everywhere: a positive offer price replaces the price.
  num get effectivePrice => offerPrice > 0 ? offerPrice : price;
  bool get free => isFree || effectivePrice <= 0;
  bool get hasOffer => offerPrice > 0 && offerPrice < price;

  /// Public identifier for URLs/links (`/courses/{slug}`).
  String get key => slug.isNotEmpty ? slug : id;

  /// The public web page for this course (also opens the app via App Links).
  String get shareUrl => '${AppConfig.siteUrl}/courses/$key';

  /// For the on-device saved list (same keys as the server's JSON).
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'slug': slug,
    'shortDescription': shortDescription,
    'thumbnailUrl': thumbnailUrl,
    'difficultyLevel': difficultyLevel,
    'category': category,
    'instructorName': instructorName,
    'isFree': isFree,
    'price': price,
    'offerPrice': offerPrice,
    'estimatedDurationMinutes': estimatedDurationMinutes,
    'averageRating': averageRating,
    'reviewCount': reviewCount,
    'enrolledCount': enrolledCount,
  };

  factory Course.fromJson(Map<String, dynamic> j) => Course(
    id: j['id'] as String,
    title: (j['title'] as String?) ?? '',
    slug: (j['slug'] as String?) ?? '',
    shortDescription: j['shortDescription'] as String?,
    description: j['description'] as String?,
    thumbnailUrl: j['thumbnailUrl'] as String?,
    difficultyLevel: j['difficultyLevel'] as String?,
    category: j['category'] as String?,
    instructorName: j['instructorName'] as String?,
    isFree: j['isFree'] == true || j['free'] == true,
    price: _num(j['price']),
    offerPrice: _num(j['offerPrice']),
    estimatedDurationMinutes: (j['estimatedDurationMinutes'] as num?)?.toInt(),
    averageRating: (j['averageRating'] as num?)?.toDouble(),
    reviewCount: (j['reviewCount'] as num?)?.toInt() ?? 0,
    enrolledCount: (j['enrolledCount'] as num?)?.toInt() ?? 0,
  );
}

class CourseModule {
  const CourseModule({required this.id, required this.title});
  final String id, title;
  factory CourseModule.fromJson(Map<String, dynamic> j) =>
      CourseModule(id: j['id'] as String, title: (j['title'] as String?) ?? '');
}

class Enrollment {
  const Enrollment({
    required this.id,
    required this.courseId,
    required this.title,
    this.thumbnail,
    this.progress = 0,
    this.status = 'ACTIVE',
  });
  final String id, courseId, title;

  /// ACTIVE, COMPLETED, CANCELLED or EXPIRED.
  final String status;

  /// Gives access to lessons (the server allows any non-CANCELLED enrolment).
  bool get hasAccess => status != 'CANCELLED' && status != 'EXPIRED';
  final String? thumbnail;
  final double progress;
  factory Enrollment.fromJson(Map<String, dynamic> j) => Enrollment(
    id: j['id'] as String,
    courseId: j['courseId'] as String,
    title: (j['title'] as String?) ?? '',
    thumbnail: j['thumbnail'] as String?,
    progress: _num(j['progressPercentage']).toDouble(),
    status: (j['status'] as String?) ?? 'ACTIVE',
  );
}

class CourseQuery {
  const CourseQuery({this.search = '', this.category});
  final String search;
  final String? category;
  @override
  bool operator ==(Object other) =>
      other is CourseQuery &&
      other.search == search &&
      other.category == category;
  @override
  int get hashCode => Object.hash(search, category);
}
