class TransactionModel {
  final String label;
  final int amount;
  final String date;
  final String type;
  TransactionModel({
    required this.label,
    required this.amount,
    required this.date,
    this.type = '',
  });
}
