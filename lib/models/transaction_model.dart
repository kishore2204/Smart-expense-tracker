class TransactionModel {
  final double amount;
  final String type;
  final String party;
  final String date;
  final String time;

  TransactionModel({
    required this.amount,
    required this.type,
    required this.party,
    required this.date,
    required this.time,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      amount: (json['amount'] ?? 0).toDouble(),
      type: json['type'] ?? '',
      party: json['party'] ?? 'Unknown',
      date: json['date'] ?? '',
      time: json['time'] ?? '',
    );
  }
}