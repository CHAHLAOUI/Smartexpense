class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    this.note = '',
    this.merchant = '',
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final DateTime date;
  final String note;
  final String merchant;

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: '${json['id']}',
        title:
            (json['title'] ?? json['merchant'] ?? json['category'] ?? 'Expense')
                .toString(),
        category: json['category'].toString(),
        amount: (json['amount'] as num).toDouble(),
        date: DateTime.parse(json['date'].toString()),
        note: (json['note'] ?? '').toString(),
        merchant: (json['merchant'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'category': category,
        'amount': amount,
        'date': date.toIso8601String().split('T').first,
        'note': note,
        'merchant': merchant,
      };
}
