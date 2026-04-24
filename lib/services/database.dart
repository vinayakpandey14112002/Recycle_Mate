import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseMethods {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final double _pointsToRupeeRate = 200.0; // 200 points = 1 rupee

  // ============ EXISTING METHODS (KEPT AS IS) ============

  Future addUserInfo(Map<String, dynamic> userInfoMap, String Id) async {
    return await _firestore.collection('users').doc(Id).set(userInfoMap);
  }

  Future addUserUploadItem(Map<String, dynamic> userInfoMap, String id, String itemId) async {
    return await _firestore
        .collection('users')
        .doc(id)
        .collection("Items")
        .doc(itemId)
        .set(userInfoMap);
  }

  Future addAdminItem(Map<String, dynamic> userInfoMap, String id) async {
    return await _firestore.collection('Request').doc(id).set(userInfoMap);
  }

  Future<Stream<QuerySnapshot>> getAdminApproval() async {
    return _firestore
        .collection('Request')
        .where("Status", isEqualTo: "Pending")
        .snapshots();
  }

  Future<Stream<QuerySnapshot>> getUserPendingRequests(String id) async {
    return _firestore
        .collection('users').doc(id).collection("Items")
        .where("Status", isEqualTo: "Pending")
        .snapshots();
  }

  Future<Stream<QuerySnapshot>> getAdminRedeemApproval() async {
    return _firestore
        .collection('Redeem')
        .where("Status", isEqualTo: "Pending")
        .snapshots();
  }

  Future<Stream<QuerySnapshot>> getUserTransactions(String id) async {
    return _firestore
        .collection('users').doc(id).collection("Redeem")
        .snapshots();
  }

  Future updateAdminRequest(String id) async {
    return await _firestore
        .collection('Request')
        .doc(id)
        .update({"Status": "Approved"});
  }

  Future updateUserRequest(String id, String itemId) async {
    return await _firestore
        .collection('users')
        .doc(id).collection("Items").doc(itemId)
        .update({"Status": "Approved"});
  }

  Future updateAdminRedeemRequest(String id) async {
    return await _firestore
        .collection('Redeem')
        .doc(id)
        .update({"Status": "Approved"});
  }

  Future updateUserRedeemRequest(String id, String itemId) async {
    return await _firestore
        .collection('users')
        .doc(id).collection("Redeem").doc(itemId)
        .update({"Status": "Approved"});
  }

  Future addUserRedeemPoints(Map<String, dynamic> userInfoMap, String id, String Redeemid) async {
    return await _firestore
        .collection('users')
        .doc(id)
        .collection("Redeem")
        .doc(Redeemid)
        .set(userInfoMap);
  }

  Future addAdminRedeemRequests(Map<String, dynamic> userInfoMap, String Redeemid) async {
    return await _firestore
        .collection("Redeem")
        .doc(Redeemid)
        .set(userInfoMap);
  }

  Future updateUserPoints(String Id, String points) async {
    return await _firestore
        .collection('users')
        .doc(Id)
        .update({"Points": points});
  }

  Future addUserEarnedPoints(Map<String, dynamic> pointsMap, String userId, String earnId) async {
    return await _firestore
        .collection("users")
        .doc(userId)
        .collection("transactions")
        .doc(earnId)
        .set(pointsMap);
  }

  // ============ IMPROVED TRANSACTION & WALLET METHODS ============

  // 1. Get category points rate
  Future<double> getCategoryPoints(String category) async {
    try {
      DocumentSnapshot snapshot = await _firestore
          .collection('categoryRates')
          .doc(category.toLowerCase())
          .get();

      if (snapshot.exists && snapshot.data() != null) {
        return (snapshot.data() as Map<String, dynamic>)['pointsPerKg']?.toDouble() ?? 100.0;
      }
      return 100.0; // default fallback
    } catch (e) {
      print('❌ Error getting category points: $e');
      return 100.0;
    }
  }

  // 2. Get admin commission percentage
  Future<double> getAdminCommission() async {
    try {
      DocumentSnapshot snapshot = await _firestore
          .collection('adminSettings')
          .doc('commission')
          .get();

      if (snapshot.exists && snapshot.data() != null) {
        return (snapshot.data() as Map<String, dynamic>)['percentage']?.toDouble() ?? 15.0;
      }
      return 15.0; // default commission
    } catch (e) {
      print('❌ Error getting admin commission: $e');
      return 15.0;
    }
  }

  // 3. Create complete transaction (collector completion)
  Future<void> createCompleteTransaction({
    required String userId,
    required String userName,
    required String category,
    required double quantity,
    required String collectorId,
    required String collectorName,
    required String requestId,
  }) async {
    try {
      // Get rates and commission
      double pointsPerKg = await getCategoryPoints(category);
      double commissionPercentage = await getAdminCommission();

      // Calculate points and commission
      double totalPoints = pointsPerKg * quantity;
      double adminCommission = totalPoints * (commissionPercentage / 100);
      double userPoints = totalPoints - adminCommission;

      // Create transaction record
      String transactionId = _firestore
          .collection('transactions')
          .doc()
          .id;

      Map<String, dynamic> transactionMap = {
        "transactionId": transactionId,
        "userId": userId,
        "userName": userName,
        "collectorId": collectorId,
        "collectorName": collectorName,
        "category": category,
        "quantity": quantity,
        "pointsPerKg": pointsPerKg,
        "totalPoints": totalPoints,
        "adminCommission": adminCommission,
        "userPoints": userPoints,
        "commissionPercentage": commissionPercentage,
        "type": "points_payout",
        "status": "completed",
        "requestId": requestId,
        "description": "Points for $category pickup by $collectorName",
        "createdAt": FieldValue.serverTimestamp(),
      };

      // Save to main transactions collection
      await _firestore.collection('transactions').doc(transactionId).set(transactionMap);

      // Save to user's transactions subcollection
      await addUserEarnedPoints(transactionMap, userId, transactionId);

      // Update user's points balance
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        int currentPoints = int.tryParse(userDoc['Points']?.toString() ?? '0') ?? 0;
        int newPoints = currentPoints + userPoints.round();
        await updateUserPoints(userId, newPoints.toString());
      }

      print('✅ Transaction completed: ${userPoints
          .round()} points to user, $adminCommission points admin commission');
    } catch (e) {
      print('❌ Transaction error: $e');
      rethrow;
    }
  }

  // 4. Get all transactions for admin wallet
  Stream<QuerySnapshot> getAllTransactions() {
    return _firestore
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // 5. Get comprehensive financial summary for admin wallet
  Future<Map<String, double>> getFinancialSummary() async {
    try {
      // Get all transactions
      QuerySnapshot transactionsSnapshot = await _firestore
          .collection('transactions')
          .get();

      double totalAdminPoints = 0;
      double totalUserPoints = 0;

      for (var doc in transactionsSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        totalAdminPoints += (data['adminCommission'] ?? 0).toDouble();
        totalUserPoints += (data['userPoints'] ?? 0).toDouble();
      }

      // Get total redeemed points from adminRedeems
      QuerySnapshot adminRedeemSnapshot = await _firestore
          .collection('adminRedeems')
          .get();

      double totalRedeemedPoints = 0;
      for (var doc in adminRedeemSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        totalRedeemedPoints += (data['pointsRedeemed'] ?? 0).toDouble();
      }

      // Calculate available points
      double availablePoints = totalAdminPoints - totalRedeemedPoints;
      if (availablePoints < 0) availablePoints = 0;

      // Convert to rupees for display
      double totalAdminRupees = totalAdminPoints / _pointsToRupeeRate;
      double totalRedeemedRupees = totalRedeemedPoints / _pointsToRupeeRate;
      double availableRupees = availablePoints / _pointsToRupeeRate;

      print('''
💰 Financial Summary:
   Total Admin Points: ${totalAdminPoints.toStringAsFixed(2)}
   Total User Points: ${totalUserPoints.toStringAsFixed(2)}
   Total Redeemed Points: ${totalRedeemedPoints.toStringAsFixed(2)}
   Available Points: ${availablePoints.toStringAsFixed(2)}
   In Rupees - Total: ₹${totalAdminRupees.toStringAsFixed(2)}, Redeemed: ₹${totalRedeemedRupees
          .toStringAsFixed(2)}, Available: ₹${availableRupees.toStringAsFixed(2)}
''');

      return {
        'totalAdminPoints': totalAdminPoints,
        'totalUserPoints': totalUserPoints,
        'totalRedeemedPoints': totalRedeemedPoints,
        'availablePoints': availablePoints,
        'totalAdminRupees': totalAdminRupees,
        'totalRedeemedRupees': totalRedeemedRupees,
        'availableRupees': availableRupees,
      };
    } catch (e) {
      print('❌ Error calculating financial summary: $e');
      return {
        'totalAdminPoints': 0,
        'totalUserPoints': 0,
        'totalRedeemedPoints': 0,
        'availablePoints': 0,
        'totalAdminRupees': 0,
        'totalRedeemedRupees': 0,
        'availableRupees': 0,
      };
    }
  }

  // 6. Add admin redeem transaction
  Future<void> addAdminRedeemTransaction(Map<String, dynamic> redeemMap, String redeemId) async {
    try {
      // Validate required fields
      if (!redeemMap.containsKey('pointsRedeemed') ||
          !redeemMap.containsKey('amountReceived')) {
        throw ArgumentError('Redeem map must contain pointsRedeemed and amountReceived');
      }

      await _firestore
          .collection("adminRedeems")
          .doc(redeemId)
          .set(redeemMap);

      print('✅ Admin redeem transaction added: $redeemId');
    } catch (e) {
      print('❌ Error adding admin redeem transaction: $e');
      rethrow;
    }
  }

  // 7. Get admin redeem history
  Stream<QuerySnapshot> getAdminRedeemHistory() {
    return _firestore
        .collection("adminRedeems")
        .orderBy("createdAt", descending: true)
        .snapshots();
  }

  // 8. Get total admin redeemed amount
  Future<double> getTotalAdminRedeemed() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('adminRedeems')
          .get();

      double totalPoints = 0;
      for (var doc in snapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        totalPoints += (data['pointsRedeemed'] ?? 0).toDouble();
      }

      return totalPoints;
    } catch (e) {
      print("❌ Error fetching total admin redeemed: $e");
      return 0;
    }
  }

  // 9. Get admin wallet summary (optimized for admin wallet)
  // REPLACE your getAdminWalletSummary method with this FIXED version:
  // REPLACE your getAdminWalletSummary method with this CORRECTED version:
  // REPLACE your getAdminWalletSummary method with this FIXED version:
  // In DatabaseMethods class - make sure this method exists
  Future<Map<String, dynamic>> getAdminWalletSummary() async {
    try {
      print('🔄 Calculating admin wallet summary...');

      double totalCommission = 0;
      double totalUserPayouts = 0;
      double redeemedAmount = 0;
      int totalTransactions = 0;

      // 1. Calculate from transactions collection
      QuerySnapshot transactionsSnapshot = await _firestore
          .collection('transactions')
          .get();

      totalTransactions = transactionsSnapshot.docs.length;

      for (var doc in transactionsSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;

        double adminCommission = (data['adminCommission'] ?? 0).toDouble();
        double userPoints = (data['userPoints'] ?? 0).toDouble();

        totalCommission += adminCommission;
        totalUserPayouts += userPoints;
      }

      // 2. Calculate redeemed amount - EXCLUDE SUSPICIOUS REDEEMS
      QuerySnapshot redeemSnapshot = await _firestore.collection('adminRedeems').get();

      for (var doc in redeemSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;

        // Skip suspicious redeems
        String status = (data['status'] ?? 'Completed').toString();
        if (status.toLowerCase() == 'suspicious') {
          continue;
        }

        double pointsRedeemed = (data['pointsRedeemed'] ?? 0).toDouble();
        redeemedAmount += pointsRedeemed;
      }

      // 3. Calculate available balance
      double availableBalance = totalCommission - redeemedAmount;

      // 4. Convert to rupees for display
      double totalCommissionRupees = totalCommission / _pointsToRupeeRate;
      double redeemedRupees = redeemedAmount / _pointsToRupeeRate;
      double availableRupees = availableBalance / _pointsToRupeeRate;

      return {
        'totalCommission': totalCommission,
        'totalUserPayouts': totalUserPayouts,
        'redeemedAmount': redeemedAmount,
        'availableBalance': availableBalance < 0 ? 0 : availableBalance,
        'totalTransactions': totalTransactions,
        'totalCommissionRupees': totalCommissionRupees,
        'redeemedRupees': redeemedRupees,
        'availableRupees': availableRupees < 0 ? 0 : availableRupees,
        'hasDataIssue': redeemedAmount > totalCommission,
      };
    } catch (e) {
      print('❌ Error getting admin wallet summary: $e');
      return {
        'totalCommission': 0,
        'totalUserPayouts': 0,
        'redeemedAmount': 0,
        'availableBalance': 0,
        'totalTransactions': 0,
        'totalCommissionRupees': 0,
        'redeemedRupees': 0,
        'availableRupees': 0,
        'hasDataIssue': false,
      };
    }
  }

  // 10. Validate if redeem is possible
  Future<bool> canRedeemAmount(double pointsToRedeem) async {
    try {
      Map<String, dynamic> summary = await getAdminWalletSummary();
      double availableBalance = summary['availableBalance'] ?? 0;
      return availableBalance >= pointsToRedeem;
    } catch (e) {
      print('❌ Error checking redeem possibility: $e');
      return false;
    }
  }

  // ============ COLLECTOR METHODS ============

  // Get collector assignments
  Stream<QuerySnapshot> getCollectorAssignments(String collectorId) {
    return _firestore
        .collection('collectorAssignments')
        .where('collectorId', isEqualTo: collectorId)
        .where('status', whereIn: ['Assigned', 'In Progress'])
        .snapshots();
  }

  // Update assignment status to completed
  Future<void> updateAssignmentStatus(String requestId, String collectorId,
      String collectorName) async {
    await _firestore
        .collection('collectorAssignments')
        .doc(requestId)
        .update({
      'status': 'Completed',
      'completedAt': FieldValue.serverTimestamp(),
      'collectorId': collectorId,
      'collectorName': collectorName,
    });
  }

  // Update collector request status
  Future<void> updateCollectorRequestStatus(String requestId) async {
    await _firestore
        .collection('collectorRequests')
        .doc(requestId)
        .update({
      'status': 'Completed',
      'completedAt': FieldValue.serverTimestamp(),
    });
  }

  // Add collector assignment (for admin assignment)
  Future<void> addCollectorAssignment(Map<String, dynamic> assignmentMap, String assignId) async {
    await _firestore
        .collection('collectorAssignments')
        .doc(assignId)
        .set(assignmentMap);
  }

  // Update collector request (for admin assignment)
  Future<void> updateCollectorRequest(String requestId, Map<String, dynamic> updateData) async {
    await _firestore
        .collection('collectorRequests')
        .doc(requestId)
        .update(updateData);
  }

  // Add this method to DatabaseMethods class for debugging
  Future<void> debugFirestoreData() async {
    try {
      print('🔍 DEBUG: Checking Firestore data structure...');

      // Check transactions collection
      QuerySnapshot transactionsSnapshot = await _firestore
          .collection('transactions')
          .get();

      print('📊 TRANSACTIONS COUNT: ${transactionsSnapshot.docs.length}');

      if (transactionsSnapshot.docs.isEmpty) {
        print('❌ No transactions found in Firestore');
      } else {
        for (var doc in transactionsSnapshot.docs) {
          var data = doc.data() as Map<String, dynamic>;
          print('💳 Transaction: ${doc.id}');
          print('   - adminCommission: ${data['adminCommission']}');
          print('   - userPoints: ${data['userPoints']}');
          print('   - totalPoints: ${data['totalPoints']}');
          print('   - category: ${data['category']}');
        }
      }

      // Check adminRedeems collection
      QuerySnapshot redeemSnapshot = await _firestore
          .collection('adminRedeems')
          .get();

      print('💰 REDEEMS COUNT: ${redeemSnapshot.docs.length}');

      for (var doc in redeemSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        print('💸 Redeem: ${doc.id}');
        print('   - pointsRedeemed: ${data['pointsRedeemed']}');
        print('   - amountReceived: ${data['amountReceived']}');
      }

      // Check if collections exist
      print('📁 Collections check:');
      List<String> collections = ['transactions', 'adminRedeems', 'Redeem'];
      for (String collection in collections) {
        try {
          QuerySnapshot snapshot = await _firestore.collection(collection).limit(1).get();
          print('   - $collection: ${snapshot.docs.length} documents');
        } catch (e) {
          print('   - $collection: ERROR - $e');
        }
      }
    } catch (e) {
      print('❌ Debug error: $e');
    }
  }

  // Add this method to create test transaction data
  Future<void> createTestTransaction() async {
    try {
      String transactionId = _firestore
          .collection('transactions')
          .doc()
          .id;

      Map<String, dynamic> testTransaction = {
        "transactionId": transactionId,
        "userId": "test_user_123",
        "userName": "Test User",
        "collectorId": "test_collector_456",
        "collectorName": "Test Collector",
        "category": "plastic",
        "quantity": 10.0,
        "pointsPerKg": 100.0,
        "totalPoints": 1000.0,
        "adminCommission": 150.0, // 15% of 1000
        "userPoints": 850.0, // 85% of 1000
        "commissionPercentage": 15.0,
        "type": "points_payout",
        "status": "completed",
        "requestId": "test_request_789",
        "description": "Test plastic pickup",
        "createdAt": FieldValue.serverTimestamp(),
      };

      await _firestore.collection('transactions').doc(transactionId).set(testTransaction);
      print('✅ Test transaction created with 150 points admin commission');
    } catch (e) {
      print('❌ Error creating test transaction: $e');
    }
  }

// Add this method to create test redeem data
  Future<void> createTestRedeem() async {
    try {
      String redeemId = DateTime
          .now()
          .millisecondsSinceEpoch
          .toString();

      Map<String, dynamic> testRedeem = {
        "redeemId": redeemId,
        "pointsRedeemed": 50.0,
        "amountReceived": 0.25, // 50 points / 200 = ₹0.25
        "upiId": "test@upi",
        "rate": _pointsToRupeeRate,
        "status": "Completed",
        "type": "points_redeem",
        "description": "Test redeem",
        "createdAt": FieldValue.serverTimestamp(),
      };

      await _firestore.collection('adminRedeems').doc(redeemId).set(testRedeem);
      print('✅ Test redeem created with 50 points redeemed');
    } catch (e) {
      print('❌ Error creating test redeem: $e');
    }
  }


  // Add this method to clean up problematic redeem data
  // REPLACE your cleanupRedeemData method with this IMPROVED version:
  Future<void> cleanupRedeemData() async {
    try {
      print('🧹 Starting comprehensive redeem data cleanup...');

      QuerySnapshot redeemSnapshot = await _firestore.collection('adminRedeems').get();
      int suspiciousCount = 0;
      int deletedCount = 0;

      // Calculate total commission to determine reasonable redeem limits
      double totalCommission = 0;
      QuerySnapshot transactionsSnapshot = await _firestore.collection('transactions').get();
      for (var doc in transactionsSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        totalCommission += (data['adminCommission'] ?? 0).toDouble();
      }

      // Set a reasonable maximum redeem limit (e.g., 80% of total commission)
      double maxReasonableRedeem = totalCommission * 0.8;
      double individualRedeemLimit = maxReasonableRedeem * 0.1; // No single redeem > 10% of max

      print('💰 Total Commission: ${totalCommission.toStringAsFixed(2)}');
      print('📊 Max Reasonable Total Redeem: ${maxReasonableRedeem.toStringAsFixed(2)}');
      print('📏 Individual Redeem Limit: ${individualRedeemLimit.toStringAsFixed(2)}');

      for (var doc in redeemSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        double pointsRedeemed = (data['pointsRedeemed'] ?? 0).toDouble();
        String status = (data['status'] ?? 'Completed').toString();

        // Skip if already marked as suspicious
        if (status.toLowerCase() == 'suspicious') {
          continue;
        }

        // Flag suspicious redeems based on reasonable limits
        bool isSuspicious = pointsRedeemed > individualRedeemLimit;

        if (isSuspicious) {
          print('🚨 Flagging suspicious redeem: ${doc.id} - ${pointsRedeemed} points');

          await _firestore.collection('adminRedeems').doc(doc.id).update({
            'status': 'Suspicious',
            'cleanupNotes': 'Auto-flagged: Redeem amount exceeds reasonable limit',
            'flaggedAt': FieldValue.serverTimestamp(),
          });
          suspiciousCount++;
        }
      }

      print('✅ Cleanup completed: $suspiciousCount marked as suspicious, $deletedCount deleted');

      // After cleanup, show the new summary
      print('\n📈 POST-CLEANUP SUMMARY:');
      await getAdminWalletSummary();
    } catch (e) {
      print('❌ Error during cleanup: $e');
    }
  }

// Add this method to delete ALL suspicious redeems (use carefully!)
  Future<void> deleteSuspiciousRedeems() async {
    try {
      print('🗑️  Deleting all suspicious redeems...');

      QuerySnapshot redeemSnapshot = await _firestore.collection('adminRedeems').get();
      int deletedCount = 0;

      for (var doc in redeemSnapshot.docs) {
        var data = doc.data() as Map<String, dynamic>;
        String status = (data['status'] ?? 'Completed').toString();

        if (status.toLowerCase() == 'suspicious') {
          await _firestore.collection('adminRedeems').doc(doc.id).delete();
          deletedCount++;
          print('🗑️  Deleted suspicious redeem: ${doc.id}');
        }
      }

      print('✅ Deleted $deletedCount suspicious redeems');
    } catch (e) {
      print('❌ Error deleting suspicious redeems: $e');
    }
  }

// Add this method to reset ALL redeem data and start fresh
  Future<void> resetAllRedeemData() async {
    try {
      print('🔄 RESETTING ALL REDEEM DATA...');

      QuerySnapshot redeemSnapshot = await _firestore.collection('adminRedeems').get();
      int totalCount = redeemSnapshot.docs.length;

      WriteBatch batch = _firestore.batch();

      for (var doc in redeemSnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      print('✅ ALL redeem data reset. Deleted $totalCount documents.');
      print('🎉 Your wallet balance should now show correctly!');
    } catch (e) {
      print('❌ Error resetting redeem data: $e');
    }
  }

// Add this method to reset redeem data (use carefully!)
  Future<void> resetRedeemData() async {
    try {
      print('🔄 Resetting redeem data...');

      QuerySnapshot redeemSnapshot = await _firestore.collection('adminRedeems').get();

      for (var doc in redeemSnapshot.docs) {
        await _firestore.collection('adminRedeems').doc(doc.id).delete();
      }

      print('✅ All redeem data reset');
    } catch (e) {
      print('❌ Error resetting redeem data: $e');
    }
  }

  // ============ UTILITY METHODS ============

  // Get points to rupee rate
  double get pointsToRupeeRate => _pointsToRupeeRate;

  // Convert points to rupees
  double pointsToRupees(double points) => points / _pointsToRupeeRate;

  // Convert rupees to points
  double rupeesToPoints(double rupees) => rupees * _pointsToRupeeRate;
}