import 'package:uuid/uuid.dart';

final _uuid = const Uuid();

class Loan {
  final String loanId;
  final String itemId;
  final DateTime borrowedDateTime;
  final DateTime dueDateTime;
  final String? userId;

  Loan.load({
    required this.loanId,
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
    this.userId,
  });

  Loan({
    required this.borrowedDateTime,
    required this.dueDateTime,
    required this.itemId,
    required String uId,
  }) : loanId = _uuid.v4(),
       userId = uId;

  factory Loan.fromJson(Map<String, dynamic> json) => Loan.load(
    loanId: json['loanId'] as String,
    itemId: json['itemId'] as String,
    borrowedDateTime: DateTime.parse(json['borrowedDateTime'] as String),
    dueDateTime: DateTime.parse(json['dueDateTime'] as String),
    userId: json['userId'] as String?,
  );

  Map<String, Object?> toJson() => {
    'loanId': loanId,
    'itemId': itemId,
    'borrowedDateTime': borrowedDateTime.toString(),
    'dueDateTime': dueDateTime.toString(),
    'userId': userId,
  };
}
