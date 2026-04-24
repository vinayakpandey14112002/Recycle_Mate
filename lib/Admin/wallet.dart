import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database.dart';
class AdminWallet extends StatefulWidget {
  const AdminWallet({super.key});
  @override
  State<AdminWallet> createState() => _AdminWalletState();
}

class _AdminWalletState extends State<AdminWallet> {
  Stream<QuerySnapshot>? transactionsStream;
  Stream<QuerySnapshot>? redeemTransactionsStream;
  double totalCommission = 0;
  double totalUserPayouts = 0;
  double availableBalance = 0;
  double redeemedAmount = 0;
  int totalTransactions = 0;
  bool isLoading = true;
  String errorMessage = '';

  final DatabaseMethods _databaseMethods = DatabaseMethods();
  final ScrollController _scrollController = ScrollController();
  final double _pointsToRupeeRate = 200.0; // 200 points = 1 rupee

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await Future.wait([
      getOnTheLoad(),
      _loadSummaryData(),
      _loadRedeemHistory(),
    ] as Iterable<Future>);
  }

  Future<void> _loadSummaryData() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      Map<String, dynamic> summary = await _databaseMethods.getAdminWalletSummary();

      setState(() {
        totalCommission = summary['totalCommission'] ?? 0;
        totalUserPayouts = summary['totalUserPayouts'] ?? 0;
        redeemedAmount = summary['redeemedAmount'] ?? 0;
        availableBalance = summary['availableBalance'] ?? 0;
        isLoading = false;
      });

      print('✅ Admin wallet data loaded successfully');
    } catch (e) {
      print('❌ Error in _loadSummaryData: $e');
      setState(() {
        errorMessage = 'Error loading wallet data: ${e.toString()}';
        totalCommission = 0;
        totalUserPayouts = 0;
        redeemedAmount = 0;
        availableBalance = 0;
        isLoading = false;
      });
    }
  }

  void _loadRedeemHistory() {
    redeemTransactionsStream = _databaseMethods.getAdminRedeemHistory();
    setState(() {});
  }

  Future<void> getOnTheLoad() async {
    transactionsStream = _databaseMethods.getAllTransactions();
    setState(() {});
  }

  // Convert points to rupees
  double _pointsToRupees(double points) {
    return points / _pointsToRupeeRate;
  }

  String formatPoints(double points) {
    return '${points.toStringAsFixed(0)} pts';
  }

  String formatMoney(double rupees) {
    return '₹${rupees.toStringAsFixed(2)}';
  }

  String formatDate(Timestamp? timestamp) {
    if (timestamp == null) return "N/A";
    return DateFormat('MMM dd, yyyy').format(timestamp.toDate());
  }

  String formatTime(Timestamp? timestamp) {
    if (timestamp == null) return "N/A";
    return DateFormat('HH:mm').format(timestamp.toDate());
  }

  // Redeem Points Function
  Future<void> _redeemPoints() async {
    final TextEditingController amountController = TextEditingController();
    final TextEditingController upiController = TextEditingController();

    final double availableRupees = _pointsToRupees(availableBalance);

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.account_balance_wallet, color: Colors.green),
              SizedBox(width: 8),
              Text('Redeem Amount'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Available Balance: ${formatMoney(availableRupees)}'),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Enter amount (₹)",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: upiController,
                decoration: const InputDecoration(
                  labelText: "Enter UPI ID",
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final double enteredAmount = double.tryParse(amountController.text) ?? 0;
                final String upiId = upiController.text.trim();

                if (enteredAmount < 1) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Minimum redeem is Rs.1 or more.')),
                    );
                  }
                  return;
                }
                if (enteredAmount > availableRupees) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('You cannot redeem more than available balance.')),
                    );
                  }
                  return;
                }
                if (upiId.isEmpty || !_isValidUpiId(upiId)) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Please enter a valid UPI ID (e.g.: name@ybl, name@paytm)'),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                  return;
                }

                Navigator.pop(context);
                final double pointsToDeduct = enteredAmount * _pointsToRupeeRate;
                await _processRedeem(pointsToDeduct, enteredAmount, upiId);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Confirm Redeem'),
            ),
          ],
        );
      },
    );
  }

  bool _isValidUpiId(String upiId) {
    if (upiId.isEmpty) return false;

    // More flexible UPI validation that accepts various formats
    final RegExp upiRegex = RegExp(
        r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z]{2,64}$|' // Standard UPI format: name@provider
        r'^[a-zA-Z0-9.\-_]{2,256}@ok\w*$|' // PhonePe format
        r'^[a-zA-Z0-9.\-_]{2,256}@paytm$|' // Paytm format
        r'^[a-zA-Z0-9.\-_]{2,256}@ybl$|' // PhonePe YBL
        r'^[a-zA-Z0-9.\-_]{2,256}@axl$' // PhonePe AXL
    );

    // Also allow common test UPI IDs
    final List<String> testUpiIds = [
      'success@upi',
      'test@upi',
      'test@okicici',
      'test@ybl',
      'test@paytm'
    ];

    return upiRegex.hasMatch(upiId) || testUpiIds.contains(upiId.toLowerCase());
  }

  Future<void> _processRedeem(double points, double rupees, String upiId) async {
    try {
      final String redeemId = DateTime
          .now()
          .millisecondsSinceEpoch
          .toString();

      final Map<String, dynamic> redeemMap = {
        "redeemId": redeemId,
        "pointsRedeemed": points,
        "amountReceived": rupees,
        "upiId": upiId,
        "rate": _pointsToRupeeRate,
        "status": "Completed",
        "type": "points_redeem",
        "description": "Redeemed ₹${rupees.toStringAsFixed(2)} to $upiId",
        "createdAt": FieldValue.serverTimestamp(),
      };

      debugPrint('Saving redeem transaction: $redeemMap');

      // Save to Firestore
      await _databaseMethods.addAdminRedeemTransaction(redeemMap, redeemId);

      // Update UI
      if (mounted) {
        setState(() {
          redeemedAmount += points;
          availableBalance -= points;
          if (availableBalance < 0) availableBalance = 0;
        });
      }

      // Reload data to ensure consistency
      await Future.delayed(const Duration(seconds: 1), _loadSummaryData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully redeemed ${formatMoney(rupees)}!'),
            backgroundColor: Colors.green,
          ),
        );
      }

      debugPrint('Redeem completed successfully');
    } catch (e) {
      debugPrint('Redeem failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Redeem failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Earnings Header with Redeem Button
  Widget _buildEarningsHeader() {
    if (isLoading) {
      return _buildLoadingHeader();
    }

    if (errorMessage.isNotEmpty) {
      return _buildErrorHeader();
    }

    double availableRupees = _pointsToRupees(availableBalance);
    double totalCommissionRupees = _pointsToRupees(totalCommission);
    double redeemedRupees = _pointsToRupees(redeemedAmount);

    // Check if there's a data issue
    bool hasDataIssue = redeemedAmount > totalCommission;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: hasDataIssue
              ? [Colors.orange.shade700, Colors.orange.shade900]
              : [Colors.purple.shade700, Colors.deepPurple.shade900],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (hasDataIssue ? Colors.orange : Colors.purple).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasDataIssue ? Icons.warning : Icons.account_balance_wallet,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDataIssue ? 'Data Issue Detected' : 'Available Balance',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      formatPoints(availableBalance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      formatMoney(availableRupees),
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                    if (hasDataIssue) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Redeemed more than earned',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Data Issue Warning and Cleanup Options
          if (hasDataIssue) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.warning, color: Colors.orange, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Data Integrity Issue',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Earned: ${formatPoints(totalCommission)} | Redeemed: ${formatPoints(
                        redeemedAmount)}',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            await _databaseMethods.cleanupRedeemData();
                            _loadSummaryData(); // Refresh data after cleanup
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon: Icon(Icons.delete, size: 16),
                          label: Text('Cleanup', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            bool confirm = await showDialog(
                              context: context,
                              builder: (context) =>
                                  AlertDialog(
                                    title: Text('Reset All Redeem Data?'),
                                    content: Text(
                                        'This will DELETE ALL redeem history and start fresh. This action cannot be undone.'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        child: Text('Cancel'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () => Navigator.pop(context, true),
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.red),
                                        child: Text('Reset All'),
                                      ),
                                    ],
                                  ),
                            );

                            if (confirm == true) {
                              await _databaseMethods.resetAllRedeemData();
                              _loadSummaryData(); // Refresh the data
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 8),
                          ),
                          icon: Icon(Icons.restart_alt, size: 16),
                          label: Text('Reset All', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Redeem Button (disabled if no balance)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: availableBalance >= _pointsToRupeeRate ? _redeemPoints : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: availableBalance >= _pointsToRupeeRate ? Colors.green : Colors
                    .grey,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.monetization_on),
              label: const Text(
                'REDEEM AMOUNT',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Stats Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                  Icons.trending_up, 'Total Earned', totalCommission, Colors.greenAccent),
              _buildStatItem(Icons.people, 'User Payouts', totalUserPayouts, Colors.orangeAccent),
              _buildStatItem(Icons.paid, 'Redeemed', redeemedAmount, Colors.redAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingHeader() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.grey.shade400, Colors.grey.shade600],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const CircularProgressIndicator(color: Colors.white),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Loading Balance...',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 8),
                    LinearProgressIndicator(
                      backgroundColor: Colors.white,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorHeader() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.red.shade700, Colors.red.shade900],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Error Loading Data',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      errorMessage.length > 50
                          ? '${errorMessage.substring(0, 50)}...'
                          : errorMessage,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadSummaryData,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red,
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String title, double value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 6),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          formatPoints(value),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // Redeem History Item
  Widget _buildRedeemHistoryItem(int index, DocumentSnapshot ds) {
    final Map<String, dynamic> data = ds.data() as Map<String, dynamic>;

    final double points = data['pointsRedeemed'] ?? 0;
    final double rupees = data['amountReceived'] ?? 0;
    final String status = data['status'] ?? 'Completed';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Colors.green.shade50, Colors.white],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.monetization_on,
                    color: Colors.green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amount Redeemed',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatPoints(points)} → ${formatMoney(rupees)}',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Rate: 200 points = ₹1 • ${formatDate(data['createdAt'])}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Transaction Item
  Widget _buildTransactionItem(int index, DocumentSnapshot ds) {
    final Map<String, dynamic> data = ds.data() as Map<String, dynamic>;

    final double commission = data['adminCommission'] ?? 0;
    final double userPayout = data['userPoints'] ?? 0;
    final double totalPoints = data['totalPoints'] ?? (commission + userPayout);
    final String category = data['category'] ?? 'N/A';
    final String collector = data['collectorName'] ?? 'Unknown Collector';
    final double quantity = data['quantity'] ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Colors.white, Colors.grey.shade50],
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Header Row
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Colors.blue.shade600, Colors.blue.shade800],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _getCategoryIcon(category),
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _capitalize(category),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${quantity}kg • By $collector',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        formatPoints(totalPoints),
                        style: TextStyle(
                          color: Colors.purple.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.withOpacity(0.2)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person, size: 14, color: Colors.red),
                                const SizedBox(width: 4),
                                Text(
                                  'User',
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatPoints(userPayout),
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '85%',
                              style: TextStyle(
                                color: Colors.red.shade600,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 24,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.arrow_forward, size: 16, color: Colors.grey),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.green.withOpacity(0.2)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.business, size: 14, color: Colors.green),
                                const SizedBox(width: 4),
                                Text(
                                  'Admin',
                                  style: TextStyle(
                                    color: Colors.green.shade700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatPoints(commission),
                              style: TextStyle(
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '15%',
                              style: TextStyle(
                                color: Colors.green.shade600,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.person, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        data['userName'] ?? 'Unknown User',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(Icons.access_time, size: 12, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${formatDate(data['createdAt'])} • ${formatTime(data['createdAt'])}',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: Column(
          children: [
            // App Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.deepPurple,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    "Earnings Wallet",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    onPressed: _initializeData,
                  ),
                ],
              ),
            ),

            // Content with Smooth Scrolling
            Expanded(
              child: RefreshIndicator(
                onRefresh: _initializeData,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Earnings Header with Redeem Button
                      _buildEarningsHeader(),

                      // Redeem History
                      StreamBuilder<QuerySnapshot>(
                        stream: redeemTransactionsStream,
                        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }

                          if (snapshot.hasError) {
                            return Text('Error: ${snapshot.error}');
                          }

                          if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(
                                    'Redemption History',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ),
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: snapshot.data!.docs.length,
                                  itemBuilder: (context, index) {
                                    return _buildRedeemHistoryItem(
                                      index,
                                      snapshot.data!.docs[index],
                                    );
                                  },
                                ),
                                const SizedBox(height: 16),
                              ],
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),

                      // Transactions List
                      StreamBuilder<QuerySnapshot>(
                        stream: transactionsStream,
                        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Colors.deepPurple,
                                ),
                              ),
                            );
                          }

                          if (snapshot.hasError) {
                            return Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                'Error loading transactions: ${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red),
                              ),
                            );
                          }

                          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                            return _buildEmptyState();
                          }

                          totalTransactions = snapshot.data!.docs.length;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'Transaction History',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              ),
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: snapshot.data!.docs.length,
                                itemBuilder: (context, index) {
                                  return _buildTransactionItem(
                                    index,
                                    snapshot.data!.docs[index],
                                  );
                                },
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods
  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'plastic':
        return Icons.local_drink;
      case 'metal':
        return Icons.iron;
      case 'glass':
        return Icons.wine_bar;
      case 'electronics':
        return Icons.computer;
      case 'paper':
        return Icons.description;
      default:
        return Icons.recycling;
    }
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet,
              size: 50,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Transactions Yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your commission earnings will appear here\nwhen collectors complete pickups',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _initializeData,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}