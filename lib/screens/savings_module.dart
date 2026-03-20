import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class SavingsModule extends StatefulWidget {
  const SavingsModule({super.key});

  @override
  State<SavingsModule> createState() => _SavingsModuleState();
}

class _SavingsModuleState extends State<SavingsModule> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> _savings = [];
  double _totalSavings = 0.0;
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
    _refreshSavings();
  }

  Future<void> _refreshSavings() async {
    setState(() => _isLoading = true);
    final data = await _dbHelper.queryAllSavings();
    double total = 0;
    for (var item in data) {
      total += (item['balance'] as num).toDouble();
    }
    setState(() {
      _savings = data;
      _totalSavings = total;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Savings', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(onPressed: _refreshSavings, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSavingsCard(
                  context,
                  'Total Personal Savings',
                  _formatCurrency(_totalSavings),
                  '', 
                  Colors.blue[700]!,
                ),
                const SizedBox(height: 30),
                const Text(
                  'Savings Accounts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _savings.isEmpty 
                  ? const Center(child: Text('No savings accounts yet.'))
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _savings.length,
                      itemBuilder: (context, index) {
                        final item = _savings[index];
                        return _buildAccountTile(
                          Icons.savings, 
                          item['name'] ?? 'Go Save', 
                          _formatCurrency((item['balance'] as num).toDouble()),
                        );
                      },
                    ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _showAddSavingsDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Create New Go Save'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _showAddSavingsDialog() {
    String name = '';
    double balance = 0.0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Savings Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Account Name (e.g. Travel)'),
              onChanged: (val) => name = val,
            ),
            TextField(
              decoration: const InputDecoration(labelText: 'Initial Deposit'),
              keyboardType: TextInputType.number,
              onChanged: (val) => balance = double.tryParse(val) ?? 0.0,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (name.isNotEmpty && balance >= 0) {
                // 1. Deduct from wallet if balance > 0
                if (balance > 0) {
                  await _dbHelper.insertTransaction({
                    'title': 'Initial Deposit to $name',
                    'amount': balance,
                    'isExpense': 1,
                    'date': DateTime.now().toString(),
                  });
                }

                // 2. Insert saving account
                await _dbHelper.insertSaving({
                  'name': name,
                  'balance': balance,
                  'interestRate': 0.0,
                });

                if (context.mounted) {
                  Navigator.pop(context);
                }
                _refreshSavings();
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsCard(BuildContext context, String title, String amount, String sub, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 8),
          Text(amount, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 14)),
          ],
        ],
      ),
    );
  }

  Widget _buildAccountTile(IconData icon, String title, String amount) {
    return Card(
      elevation: 0,
      color: Colors.grey[50],
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: Colors.blue),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }
}
