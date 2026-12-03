/// Represents a single monthly payment/installment note inside a fixed
/// commitment (سلفة أو قسط), completely isolated from regular monthly expenses.
class CommitmentPayment {
  final String id;
  final String commitmentId;
  final double amount;
  final String? note;
  final DateTime dateTime;
  final DateTime createdAt;
  final DateTime updatedAt;

  const CommitmentPayment({
    required this.id,
    required this.commitmentId,
    required this.amount,
    this.note,
    required this.dateTime,
    required this.createdAt,
    required this.updatedAt,
  });

  CommitmentPayment copyWith({
    String? id,
    String? commitmentId,
    double? amount,
    String? note,
    bool clearNote = false,
    DateTime? dateTime,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CommitmentPayment(
      id: id ?? this.id,
      commitmentId: commitmentId ?? this.commitmentId,
      amount: amount ?? this.amount,
      note: clearNote ? null : (note ?? this.note),
      dateTime: dateTime ?? this.dateTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'commitment_id': commitmentId,
      'amount': amount,
      'note': note,
      'date_time': dateTime.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory CommitmentPayment.fromMap(Map<String, dynamic> map) {
    return CommitmentPayment(
      id: map['id'] as String,
      commitmentId: map['commitment_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String?,
      dateTime: DateTime.fromMillisecondsSinceEpoch(map['date_time'] as int),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'commitmentId': commitmentId,
      'amount': amount,
      'note': note,
      'dateTime': dateTime.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory CommitmentPayment.fromJson(Map<String, dynamic> json) {
    return CommitmentPayment(
      id: json['id'] as String,
      commitmentId: json['commitmentId'] as String,
      amount: (json['amount'] as num).toDouble(),
      note: json['note'] as String?,
      dateTime: DateTime.parse(json['dateTime'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
