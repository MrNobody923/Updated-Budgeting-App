import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class BillsModule extends StatefulWidget {
  const BillsModule({super.key});

  @override
  State<BillsModule> createState() => _BillsModuleState();
}

class _BillsModuleState extends State<BillsModule> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _bills = [];
  bool _isLoading = true;

  String _formatCurrency(double amount) {
    String parts = amount.toStringAsFixed(2);
    List<String> split = parts.split('.');
    String integerPart = split[0];
    String decimalPart = split[1];
    
    RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    String result = integerPart.replaceAllMapped(reg, (Match m) => '${m[1]},');
    
    return '₱ $result.$decimalPart';
  }

  @override
  void initState() {
    super.initState();
    _refreshBills();
  }

  Future<void> _refreshBills() async {
    setState(() => _isLoading = true);
    final data = await _dbHelper.queryAllBills();
    setState(() {
      _bills = data.where((b) => b['isPaid'] == 0).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bills & Expenses', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(onPressed: _refreshBills, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Upcoming Bills',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _bills.isEmpty 
                  ? const Center(child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text('No unpaid bills added yet.'),
                    ))
                  : Column(
                      children: _bills.map((bill) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: _buildBillItem(bill),
                        );
                      }).toList(),
                    ),
                const SizedBox(height: 30),
                const Text(
                  'Categories',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  childAspectRatio: 1.5,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    _buildCategoryCard('Utilities', Icons.lightbulb_outline, Colors.orange),
                    _buildCategoryCard('Telecoms', Icons.phone_android, Colors.blue),
                    _buildCategoryCard('Credit Cards', Icons.credit_card, Colors.green),
                    _buildCategoryCard('Insurance', Icons.verified_user_outlined, Colors.purple),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddBillDialog,
        label: const Text('Add Bill'),
        icon: const Icon(Icons.payment),
      ),
    );
  }

  void _showAddBillDialog() {
    String title = '';
    double amount = 0.0;
    String date = '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Bill'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Biller Name'),
              onChanged: (val) => title = val,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Amount'),
              keyboardType: TextInputType.number,
              onChanged: (val) => amount = double.tryParse(val) ?? 0.0,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Due Date (e.g. Oct 25)'),
              onChanged: (val) => date = val,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (title.isNotEmpty && amount > 0) {
                await _dbHelper.insertBill({
                  'title': title,
                  'amount': amount,
                  'dueDate': date,
                  'isPaid': 0,
                });
                if (context.mounted) {
                  Navigator.pop(context);
                }
                _refreshBills();
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildBillItem(Map<String, dynamic> bill) {
    final title = bill['title'] ?? 'Bill';
    final amount = (bill['amount'] as num).toDouble();
    final dueDate = bill['dueDate'] ?? '';
    
    return Card(
      elevation: 0,
      color: Colors.grey[50],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.withOpacity(0.1),
          child: const Icon(Icons.receipt, color: Colors.blue),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Due $dueDate'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(_formatCurrency(amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => _payBill(bill),
              child: const Text('PAY NOW', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _payBill(Map<String, dynamic> bill) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pay Bill?'),
        content: Text('Do you want to pay ${bill['title']} for ${_formatCurrency((bill['amount'] as num).toDouble())}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Pay')),
        ],
      ),
    );

    if (confirmed == true) {
      // 1. Mark as paid in bills table
      final db = await _dbHelper.database;
      await db.update('bills', {'isPaid': 1}, where: 'id = ?', whereArgs: [bill['id']]);

      // 2. Add as transaction
      await _dbHelper.insertTransaction({
        'title': 'Paid Bill: ${bill['title']}',
        'amount': bill['amount'],
        'isExpense': 1,
        'date': DateTime.now().toString(),
      });

      _refreshBills();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Paid ${bill['title']} successfully!')),
        );
      }
    }
  }

  Widget _buildCategoryCard(String title, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
