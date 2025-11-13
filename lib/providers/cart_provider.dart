import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CartItem {
  final String id;
  final String name;
  final double price;
  int quantity;

  CartItem({
    required this.id,
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final id = json['id'] ?? '';
    final name = json['name'] ?? '';

    double price = 0.0;
    try {
      final dynamic rawPrice = json['price'];
      if (rawPrice == null) {
        price = 0.0;
      } else if (rawPrice is int) {
        price = rawPrice.toDouble();
      } else if (rawPrice is double) {
        price = rawPrice;
      } else if (rawPrice is String) {
        price = double.tryParse(rawPrice) ?? 0.0;
      } else {
        price = 0.0;
      }
    } catch (e) {
      print('Error parsing price: ${json['price']} with error: $e');
      price = 0.0;
    }

    int quantity = 1;
    try {
      final dynamic rawQty = json['quantity'];
      if (rawQty == null) {
        quantity = 1;
      } else if (rawQty is int) {
        quantity = rawQty;
      } else if (rawQty is String) {
        quantity = int.tryParse(rawQty) ?? 1;
      } else {
        quantity = 1;
      }
    } catch (e) {
      print('Error parsing quantity: ${json['quantity']} with error: $e');
      quantity = 1;
    }

    return CartItem(
      id: id,
      name: name,
      price: price,
      quantity: quantity,
    );
  }
}

class CartProvider with ChangeNotifier {
  CartProvider() {
    print('CartProvider created.');
  }

  void initializeAuthListener() {
    print('CartProvider auth listener initialized');
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        print('User logged out, clearing cart.');
        _userId = null;
        _items = [];
      } else {
        print('User logged in: ${user.uid}. Fetching cart...');
        _userId = user.uid;
        _fetchCart();
      }
      notifyListeners();
    });
  }

  Future<void> clearCart() async {
    _items = [];

    if (_userId != null) {
      try {
        await _firestore.collection('userCarts').doc(_userId).set({
          'cartItems': [],
        });
        print('Firestore cart cleared.');
      } catch (e) {
        print('Error clearing Firestore cart: $e');
      }
    }

    notifyListeners();
  }

  Future<void> _fetchCart() async {
    if (_userId == null) return;

    try {
      final doc = await _firestore.collection('userCarts').doc(_userId).get();

      if (doc.exists && doc.data() != null && doc.data()!['cartItems'] != null) {
        final List<dynamic> cartData = doc.data()!['cartItems'];
        _items = [];
        for (var item in cartData) {
          try {
            final mapItem = Map<String, dynamic>.from(item);
            final cartItem = CartItem.fromJson(mapItem);
            _items.add(cartItem);
          } catch (e) {
            print('Failed to parse cart item: $item with error: $e');
          }
        }
        print('Cart fetched successfully: ${_items.length} items');
      } else {
        print('No cart data found or cartItems is null.');
        _items = [];
      }
    } catch (e) {
      print('Error fetching cart: $e');
      _items = [];
    }
    notifyListeners();
  }

  Future<void> _saveCart() async {
    if (_userId == null) return;

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      await _firestore.collection('userCarts').doc(_userId).set({
        'cartItems': cartData,
      });
      print('Cart saved to Firestore');
    } catch (e) {
      print('Error saving cart: $e');
    }
  }

  List<CartItem> _items = [];
  List<CartItem> get items => _items;

  String? _userId;
  StreamSubscription<User?>? _authSubscription;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int get itemCount {
    int total = 0;
    for (var item in _items) {
      total += item.quantity;
    }
    return total;
  }

  double get subtotal {
    double total = 0.0;
    for (var item in _items) {
      total += item.price * item.quantity;
    }
    return total;
  }

  double get vat => subtotal * 0.12;

  double get totalPriceWithVat => subtotal + vat;

  double get totalPrice => totalPriceWithVat;

  /// Validate stock before adding item to cart
  Future<bool> canAddToCart(String productId, int quantityToAdd) async {
    try {
      final doc = await _firestore.collection('products').doc(productId).get();
      if (!doc.exists) return false;

      final data = doc.data();
      if (data == null) return false;

      final dynamic stockRaw = data['stock'];
      int stock = 0;

      if (stockRaw == null) {
        stock = 0;
      } else if (stockRaw is int) {
        stock = stockRaw;
      } else if (stockRaw is double) {
        stock = stockRaw.toInt();
      } else if (stockRaw is String) {
        stock = int.tryParse(stockRaw) ?? 0;
      } else {
        stock = 0;
      }

      // Check current cart quantity for this product
      int currentInCart = 0;
      var existingIndex = _items.indexWhere((item) => item.id == productId);
      if (existingIndex != -1) {
        currentInCart = _items[existingIndex].quantity;
      }

      // Validate if adding quantity exceeds stock
      return (currentInCart + quantityToAdd) <= stock;
    } catch (e) {
      print('Error checking stock for product $productId: $e');
      return false;
    }
  }

  /// Adds item to cart if stock available
  Future<bool> addItem(String id, String name, double price,
      {required int quantity}) async {
    if (price.isNaN || price < 0) {
      print('Warning: Invalid price $price for item $name, defaulting to 0.');
      price = 0.0;
    }

    bool canAdd = await canAddToCart(id, quantity);
    if (!canAdd) {
      print('Cannot add $quantity of $name to cart due to insufficient stock.');
      return false;
    }

    var index = _items.indexWhere((item) => item.id == id);
    if (index != -1) {
      _items[index].quantity += quantity;
    } else {
      _items.add(CartItem(id: id, name: name, price: price, quantity: quantity));
    }

    await _saveCart();
    notifyListeners();
    return true;
  }

  void removeItem(String id) {
    _items.removeWhere((item) => item.id == id);

    _saveCart();
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  /// Place order and reduce stock atomically
  Future<void> placeOrder() async {
    if (_userId == null || _items.isEmpty) {
      throw Exception('Cart is empty or user is not logged in.');
    }

    final batch = _firestore.batch();

    try {
      final List<Map<String, dynamic>> cartData =
      _items.map((item) => item.toJson()).toList();

      final int count = itemCount;

      // Add the order document
      final orderRef = _firestore.collection('orders').doc();
      batch.set(orderRef, {
        'userId': _userId,
        'items': cartData,
        'subtotal': subtotal,
        'vat': vat,
        'totalPriceWithVat': totalPriceWithVat,
        'itemCount': count,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Decrement stock for each product
      for (var item in _items) {
        final productRef = _firestore.collection('products').doc(item.id);

        // Use Firestore transaction to ensure stock doesn't go negative
        batch.update(productRef, {
          'stock': FieldValue.increment(-item.quantity),
        });
      }

      // Commit the batch update
      await batch.commit();

      // Clear cart on successful order
      _items = [];
      await _saveCart();
      notifyListeners();
    } catch (e) {
      print('Error placing order: $e');
      throw e;
    }
  }
}
