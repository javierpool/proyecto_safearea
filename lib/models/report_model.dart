class Report {
  final String id;
  final String userId;
  final String type;
  final String title;
  final String description;
  final String location;
  final String status;
  final List<String> images;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> verifiedBy;
  final bool isActive;

  Report({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.status,
    required this.images,
    required this.createdAt,
    required this.updatedAt,
    required this.verifiedBy,
    required this.isActive,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'title': title,
      'description': description,
      'location': location,
      'status': status,
      'images': images,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'verifiedBy': verifiedBy,
      'isActive': isActive,
    };
  }

  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: map['id'],
      userId: map['userId'],
      type: map['type'],
      title: map['title'],
      description: map['description'],
      location: map['location'],
      status: map['status'],
      images: List<String>.from(map['images']),
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
      verifiedBy: List<String>.from(map['verifiedBy']),
      isActive: map['isActive'],
    );
  }

  Report copyWith({
    String? type,
    String? title,
    String? description,
    String? location,
    String? status,
    List<String>? images,
    DateTime? updatedAt,
    List<String>? verifiedBy,
    bool? isActive,
  }) {
    return Report(
      id: id,
      userId: userId,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      status: status ?? this.status,
      images: images ?? this.images,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      isActive: isActive ?? this.isActive,
    );
  }
}