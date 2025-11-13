import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
      ),
      body: user == null
          ? const Center(
        child: Text('Please log in to see your orders.'),
      )
          : StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('You have not placed any orders yet.'),
            );
          }

          final orderDocs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: orderDocs.length,
            itemBuilder: (context, index) {
              final doc = orderDocs[index];
              final orderData = doc.data() as Map<String, dynamic>? ?? {};

              final Timestamp? timestamp = orderData['createdAt'] as Timestamp?;
              final String formattedDate = timestamp != null
                  ? DateFormat('MM/dd/yyyy hh:mm a').format(timestamp.toDate())
                  : 'No date';

              final String status = (orderData['status'] ?? 'Unknown').toString();
              final String statusLower = status.toLowerCase();

              final dynamic rawTotal = orderData['totalPrice'];
              final double totalPrice = (rawTotal is num) ? rawTotal.toDouble() : 0.0;
              final String formattedTotal = '₱${totalPrice.toStringAsFixed(2)}';

              // Show Cancel button only if status is Pending or Processing (case insensitive)
              final bool canCancel = statusLower == 'pending' || statusLower == 'processing';

              return Card(
                margin: const EdgeInsets.all(8.0),
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Order ID: ${doc.id}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        subtitle: Text(
                          'Total: $formattedTotal\nDate: $formattedDate',
                        ),
                        trailing: Chip(
                          label: Text(
                            status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          backgroundColor: statusLower == 'pending'
                              ? Colors.orange
                              : statusLower == 'processing'
                              ? Colors.blue
                              : statusLower == 'shipped'
                              ? Colors.deepPurple
                              : statusLower == 'delivered'
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),
                      if (canCancel)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () async {
                              final bool? confirm = await showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Cancel Order'),
                                  content: const Text(
                                      'Are you sure you want to cancel this order?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(ctx).pop(false),
                                      child: const Text('No'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.of(ctx).pop(true),
                                      child: const Text('Yes'),
                                    ),
                                  ],
                                ),
                              );

                              if (confirm == true) {
                                try {
                                  // Update order status to Cancelled
                                  await FirebaseFirestore.instance
                                      .collection('orders')
                                      .doc(doc.id)
                                      .update({'status': 'Cancelled'});

                                  // Add a notification for the user
                                  final User? currentUser =
                                      FirebaseAuth.instance.currentUser;
                                  if (currentUser != null) {
                                    await FirebaseFirestore.instance
                                        .collection('notifications')
                                        .add({
                                      'userId': currentUser.uid,
                                      'title': 'Order Cancelled',
                                      'message':
                                      'Your order ${doc.id} has been cancelled successfully.',
                                      'timestamp': FieldValue.serverTimestamp(),
                                      'read': false,
                                    });
                                  }

                                  // Show success dialog
                                  await showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Order Cancelled'),
                                      content: const Text(
                                          'Your order has been cancelled successfully.'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.of(ctx).pop(),
                                          child: const Text('OK'),
                                        ),
                                      ],
                                    ),
                                  );

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Order cancelled successfully')),
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Failed to cancel order: $e')),
                                  );
                                }
                              }
                            },
                            child: const Text(
                              'Cancel Order',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
