import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../models/booking_model.dart';
import '../../theme/app_colors.dart';
import 'traveller_main_screen.dart';

class PaymentScreen extends StatefulWidget {
  final BookingModel booking;

  const PaymentScreen({super.key, required this.booking});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  static const String _apiBaseUrl = 'https://www.thelocalsexp.com';

  bool _isProcessing = false;
  String? _statusMessage;
  String? _errorMessage;
  String? _currentOrderId;
  late Razorpay _razorpay;

  BookingModel get booking => widget.booking;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _openRazorpayCheckout() async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _statusMessage = 'Creating secure payment order...';
    });

    try {
      final amountInPaise = (booking.totalPrice * 100).round();
      if (amountInPaise < 100) {
        throw Exception('Booking amount must be at least ₹1.');
      }

      // STEP 1: Create Razorpay Order on Firebase backend
      final orderResp = await http
          .post(
            Uri.parse('$_apiBaseUrl/api/create-order'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'amount': amountInPaise,
              'currency': 'INR',
              'receipt': booking.id,
            }),
          )
          .timeout(const Duration(seconds: 20));

      Map<String, dynamic> orderData = {};
      try {
        orderData = jsonDecode(orderResp.body) as Map<String, dynamic>;
      } catch (_) {
        throw Exception('Payment server returned an unexpected response (${orderResp.statusCode}).');
      }

      if (orderResp.statusCode != 200 || orderData['order_id'] == null) {
        throw Exception(orderData['error'] ?? 'Failed to create payment order (${orderResp.statusCode}).');
      }

      final orderId = orderData['order_id'] as String;
      final keyId = orderData['key_id'] as String?;
      if (keyId == null || keyId.isEmpty) {
        throw Exception('Razorpay Key ID missing from server response.');
      }

      _currentOrderId = orderId;

      // STEP 2: Open Razorpay Checkout Modal with server-created order_id
      final options = {
        'key': keyId,
        'order_id': orderId,
        'amount': orderData['amount'] ?? amountInPaise,
        'currency': orderData['currency'] ?? 'INR',
        'name': 'THE LOCALS',
        'description': 'Experience Booking - ${booking.experienceTitle}',
        'prefill': {
          'name': booking.travellerName,
          'contact': booking.travellerPhone.isNotEmpty ? booking.travellerPhone : '',
          'email': booking.travellerEmail.isNotEmpty ? booking.travellerEmail : '',
        },
        'notes': {
          'bookingId': booking.id,
        },
        'theme': {
          'color': '#13352B',
        },
      };

      if (!mounted) return;
      setState(() {
        _statusMessage = 'Opening Razorpay checkout...';
      });
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error initiating Razorpay checkout: $e');
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _isProcessing = false;
        _statusMessage = null;
        _errorMessage = msg;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.brandRed),
      );
    }
  }

  Future<void> _handlePaymentSuccess(PaymentSuccessResponse response) async {
    if (!mounted) return;
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
      _statusMessage = 'Verifying payment signature...';
    });

    try {
      final orderId = response.orderId ?? _currentOrderId ?? '';
      final paymentId = response.paymentId ?? '';
      final signature = response.signature ?? '';

      // STEP 3: Verify HMAC-SHA256 signature on backend (also marks booking paid in Firestore)
      final verifyResp = await http
          .post(
            Uri.parse('$_apiBaseUrl/api/verify-payment'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'razorpay_order_id': orderId,
              'razorpay_payment_id': paymentId,
              'razorpay_signature': signature,
              'bookingId': booking.id,
            }),
          )
          .timeout(const Duration(seconds: 20));

      Map<String, dynamic> verifyData = {};
      try {
        verifyData = jsonDecode(verifyResp.body) as Map<String, dynamic>;
      } catch (_) {
        throw Exception('Verification server returned an unexpected response.');
      }

      if (verifyResp.statusCode != 200 || verifyData['success'] != true) {
        throw Exception(verifyData['error'] ?? 'Payment signature verification failed.');
      }

      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _statusMessage = null;
      });
      _showSuccessDialog();
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _isProcessing = false;
        _statusMessage = null;
        _errorMessage = msg;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment verification failed: $msg'), backgroundColor: AppColors.brandRed),
      );
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    if (!mounted) return;
    final msg = response.message?.isNotEmpty == true
        ? response.message!
        : 'Payment was cancelled or failed. Please try again.';
    setState(() {
      _isProcessing = false;
      _statusMessage = null;
      _errorMessage = msg;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.brandRed,
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('External Wallet selected: ${response.walletName}')),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.travellerLightMint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle, size: 54, color: AppColors.travellerForestDark),
            ),
            const SizedBox(height: 16),
            const Text(
              'Booking Request Submitted!',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Your payment for "${booking.experienceTitle}" is verified and successful. The request has been sent to Host ${booking.guideName} for confirmation.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.travellerForestDark,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const TravellerMainScreen(initialTab: 2),
                    ),
                    (route) => false,
                  );
                },
                child: const Text('Go to My Bookings'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.travellerForestDark,
        title: const Text('SECURE CHECKOUT', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary Card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ORDER SUMMARY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 1.0)),
                    const SizedBox(height: 8),
                    Text(booking.experienceTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                    const SizedBox(height: 4),
                    Text('Date: ${booking.bookingDate} · ${booking.numberOfTravelers} Guests', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount Payable', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        Text('₹${booking.totalPrice.toInt()}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            const Text('PAYMENT GATEWAY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted, letterSpacing: 1.0)),
            const SizedBox(height: 10),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.travellerForestDark, width: 1.8),
              ),
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(Icons.verified_user, color: AppColors.travellerForestDark, size: 28),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Razorpay Secure Checkout',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.travellerForestDark),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pay securely via UPI (GPay, PhonePe, Paytm), Credit/Debit Cards, NetBanking, or Wallets.',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.35),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.brandRed, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(fontSize: 12, color: AppColors.brandRed, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_statusMessage != null) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.travellerForestDark)),
                  const SizedBox(width: 10),
                  Text(_statusMessage!, style: const TextStyle(fontSize: 12, color: AppColors.travellerForestDark, fontWeight: FontWeight.w600)),
                ],
              ),
            ],

            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.travellerForestDark,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _isProcessing ? null : _openRazorpayCheckout,
                child: _isProcessing
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text('Pay ₹${booking.totalPrice.toInt()} Securely', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
