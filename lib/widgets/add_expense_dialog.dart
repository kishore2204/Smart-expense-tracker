import 'package:flutter/material.dart';

class AddExpenseDialog extends StatefulWidget {
  final Function(double amount, String category, String description,
      String merchant, String type) onSave;
  final Map<String, dynamic>? transactionData;
  final bool isEditing;

  const AddExpenseDialog({
    super.key,
    required this.onSave,
    this.transactionData,
    this.isEditing = false,
  });

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController merchantController = TextEditingController();
  String selectedCategory = 'Unassigned';
  String selectedType = 'debit';
  final List<String> categories = [
    'Unassigned',
    'Food & Dining',
    'Entertainment',
    'Transport',
    'Shopping',
    'Bills & Utilities',
    'Rent / Housing',
    'Healthcare',
    'Education',
    'Income',
    'Cashback',
    'Others',
  ];
  final List<String> types = ['debit', 'credit'];

  @override
  void initState() {
    super.initState();
    // If editing, populate fields with existing transaction data
    if (widget.isEditing && widget.transactionData != null) {
      amountController.text = (widget.transactionData!['amount'] ?? 0).toString();
      merchantController.text = widget.transactionData!['party'] ?? '';
      descriptionController.text = widget.transactionData!['description'] ?? '';
      selectedCategory = widget.transactionData!['category'] ?? 'Unassigned';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Transaction' : 'Add Expense'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixText: '₹ ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Show type selector for both add and edit
            Column(
              children: [
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: InputDecoration(
                    labelText: 'Transaction Type',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  items: types.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value == 'debit' ? 'Expense (Debit)' : 'Income (Credit)'),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      selectedType = newValue!;
                    });
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),
            TextField(
              controller: merchantController,
              decoration: InputDecoration(
                labelText: 'Merchant/Store Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: categories.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  selectedCategory = newValue!;
                });
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (amountController.text.isNotEmpty &&
                merchantController.text.isNotEmpty) {
              widget.onSave(
                double.parse(amountController.text),
                selectedCategory,
                descriptionController.text,
                merchantController.text,
                selectedType,
              );
              // Don't close here - let parent handle it
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please fill in all required fields'),
                ),
              );
            }
          },
          child: Text(widget.isEditing ? 'Update' : 'Save'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    merchantController.dispose();
    super.dispose();
  }
}
