import 'package:flutter/material.dart';
import '../constants/category_constants.dart';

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
  bool isSaving = false;
  
  // Use shared categories list
  List<String> get categories => CategoryConstants.categories;
  final List<String> types = ['debit', 'credit'];

  @override
  void initState() {
    super.initState();
    // If editing, populate fields with existing transaction data
    if (widget.isEditing && widget.transactionData != null) {
      amountController.text = (widget.transactionData!['amount'] ?? 0).toString();
      merchantController.text = widget.transactionData!['party'] ?? '';
      descriptionController.text = widget.transactionData!['description'] ?? '';
      // Normalize category to ensure it matches dropdown values
      selectedCategory = CategoryConstants.normalize(
        widget.transactionData!['category'] ?? 'Unassigned'
      );
      // Set type from transaction data (debit/credit)
      selectedType = widget.transactionData!['type'] ?? 'debit';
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
          onPressed: isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: isSaving 
            ? null 
            : () async {
            if (amountController.text.isEmpty ||
                merchantController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please fill in all required fields'),
                ),
              );
              return;
            }

            // Validate amount
            try {
              double.parse(amountController.text);
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Please enter a valid amount'),
                ),
              );
              return;
            }

            setState(() => isSaving = true);

            try {
              // Call parent's async onSave and wait for it
              await widget.onSave(
                double.parse(amountController.text),
                selectedCategory,
                descriptionController.text,
                merchantController.text,
                selectedType,
              );
              
              // If we get here, save was successful
              // Dialog will be closed by parent's Navigator.pop()
              // This gives time for the state update
              if (mounted) {
                setState(() => isSaving = false);
              }
            } catch (e) {
              if (mounted) {
                setState(() => isSaving = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                );
              }
            }
          },
          child: isSaving
            ? const SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(widget.isEditing ? 'Update' : 'Save'),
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
