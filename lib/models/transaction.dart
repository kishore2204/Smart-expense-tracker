class Transaction {
  final double amount;
  final String merchant;
  final String type; // 'Debit' or 'Credit'
  final DateTime dateTime;
  final String category;
  final String description;

  static List<Transaction> transactionList = [];

  Transaction({
    required this.amount,
    required this.merchant,
    required this.type,
    required this.dateTime,
    required this.category,
    required this.description,
  });

  static void addTransaction(Transaction transaction) {
    transactionList.add(transaction);
  }

  static List<Transaction> getAllTransactions() {
    return transactionList;
  }
}

