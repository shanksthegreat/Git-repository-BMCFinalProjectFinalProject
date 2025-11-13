import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class OrderCard extends StatelessWidget {
  final Map<String, dynamic> orderData;

  // Callbacks for button presses
  final VoidCallback? onCancel;
  final VoidCallback? onReturn;

  const OrderCard({
    super.key,
    required this.orderData,
    this.onCancel,
    this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    final Timestamp? timestamp = orderData['createdAt'];
    final String formattedDate = timestamp != null
        ? DateFormat('MM/dd/yyyy - hh:mm a').format(timestamp.toDate())
        : 'Date not available';

    final status = (orderData['status'] ?? '').toString().toLowerCase();

    // Determine if Cancel / Return buttons should be shown
    bool canCancel = status == 'pending' || status == 'processing';
    bool canReturn = status == 'delivered';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: Text(
                'Total: ₱${(orderData['totalPrice'] as double).toStringAsFixed(2)}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 18),
              ),
              subtitle: Text(
                'Items: ${orderData['itemCount']}\nStatus: ${orderData['status']}',
              ),
              trailing: Text(
                formattedDate,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              isThreeLine: true,
            ),
            if (canCancel || canReturn)
              Padding(
                padding: const EdgeInsets.only(top: 8.0, right: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (canCancel)
                      ElevatedButton(
                        onPressed: onCancel,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                        ),
                        child: const Text('Cancel Order'),
                      ),
                    if (canReturn)
                      ElevatedButton(
                        onPressed: onReturn,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orangeAccent,
                        ),
                        child: const Text('Request Return'),
                      ),
                  ].map((widget) => Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: widget,
                  )).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
