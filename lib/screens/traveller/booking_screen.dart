import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../models/booking_model.dart';
import '../../models/experience_model.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/booking_repository.dart';
import '../../theme/app_colors.dart';
import '../login_screen.dart';
import 'payment_screen.dart';

class BookingScreen extends StatefulWidget {
  final ExperienceModel experience;

  const BookingScreen({super.key, required this.experience});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final BookingRepository _bookingRepo = BookingRepository();
  final AuthRepository _authRepo = AuthRepository();
  final TextEditingController _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 2));
  FixedDepartureBatch? _selectedBatch;
  int _travelersCount = 1;
  bool _isSubmitting = false;

  ExperienceModel get exp => widget.experience;

  bool get _hasFixedDepartures =>
      exp.departureType == 'fixed' && exp.fixedDepartureDates.isNotEmpty;

  bool _isDateBlocked(DateTime date) {
    final key = DateFormat('yyyy-MM-dd').format(date);
    return exp.blockedDates.contains(key);
  }

  @override
  void initState() {
    super.initState();
    if (_hasFixedDepartures) {
      _selectedBatch = exp.fixedDepartureDates.first;
      final parsed = DateTime.tryParse(_selectedBatch!.date);
      if (parsed != null) _selectedDate = parsed;
    } else {
      // Find first unblocked date starting 2 days from now
      var candidate = DateTime.now().add(const Duration(days: 2));
      for (int i = 0; i < 90; i++) {
        if (!_isDateBlocked(candidate)) break;
        candidate = candidate.add(const Duration(days: 1));
      }
      _selectedDate = candidate;
    }
  }

  int get _maxSelectableTravelers {
    if (_hasFixedDepartures && _selectedBatch != null && _selectedBatch!.seatsAvailable > 0) {
      return _selectedBatch!.seatsAvailable;
    }
    return exp.maxGroupSize > 0 ? exp.maxGroupSize : 20;
  }

  double get pricePerPerson => exp.getPriceForGuests(_travelersCount);
  double get totalPrice => pricePerPerson * _travelersCount;

  Future<void> _handleConfirmBooking() async {
    if (_hasFixedDepartures && _selectedBatch == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a fixed departure batch.'),
          backgroundColor: AppColors.brandRed,
        ),
      );
      return;
    }
    if (!_hasFixedDepartures && _isDateBlocked(_selectedDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This date is blocked by the host. Please select another date.'),
          backgroundColor: AppColors.brandRed,
        ),
      );
      return;
    }

    final user = _authRepo.currentUser;
    if (user == null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.lock_outline, color: Color(0xFF0284C7)),
              SizedBox(width: 8),
              Text('Sign In Required', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            'To reserve your spot and confirm your itinerary with the local host, please sign in or create a traveller account.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen(role: 'traveller')),
                );
              },
              child: const Text('Sign In / Register'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final userProfile = await _authRepo.getUserProfile(user.uid);

      final newBooking = BookingModel(
        experienceId: exp.id,
        experienceTitle: exp.title,
        experienceImage: exp.images.isNotEmpty ? exp.images.first : '',
        travellerId: user.uid,
        travellerName: userProfile?.name ?? user.email ?? 'Traveller',
        travellerEmail: user.email ?? '',
        travellerPhone: userProfile?.phone ?? '',
        guideId: exp.guideId,
        guideName: exp.guideName,
        bookingDate: _hasFixedDepartures && _selectedBatch != null
            ? _selectedBatch!.date
            : DateFormat('yyyy-MM-dd').format(_selectedDate),
        numberOfTravelers: _travelersCount,
        totalPrice: totalPrice,
        status: 'pending',
        specialRequests: _hasFixedDepartures && _selectedBatch != null && _selectedBatch!.batchLabel.isNotEmpty
            ? '[Batch: ${_selectedBatch!.batchLabel}] ${_notesController.text.trim()}'.trim()
            : _notesController.text.trim(),
      );

      final createdDocId = await _bookingRepo.createBooking(newBooking);

      if (!mounted) return;

      final bookingWithId = BookingModel(
        id: createdDocId,
        experienceId: newBooking.experienceId,
        experienceTitle: newBooking.experienceTitle,
        experienceImage: newBooking.experienceImage,
        travellerId: newBooking.travellerId,
        travellerName: newBooking.travellerName,
        travellerEmail: newBooking.travellerEmail,
        travellerPhone: newBooking.travellerPhone,
        guideId: newBooking.guideId,
        guideName: newBooking.guideName,
        bookingDate: newBooking.bookingDate,
        numberOfTravelers: newBooking.numberOfTravelers,
        totalPrice: newBooking.totalPrice,
        status: newBooking.status,
        specialRequests: newBooking.specialRequests,
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => PaymentScreen(booking: bookingWithId)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: AppColors.brandRed),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.travellerForestDark,
        title: const Text('CONFIRM BOOKING', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Header Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: exp.images.isNotEmpty ? exp.images.first : 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=600&q=80',
                          width: 70,
                          height: 70,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            width: 70,
                            height: 70,
                            color: AppColors.travellerForestDark.withValues(alpha: 0.1),
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 70,
                            height: 70,
                            color: AppColors.travellerForestDark,
                            child: const Icon(Icons.image, color: Colors.white54, size: 28),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(exp.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text('Host: ${exp.guideName}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Date / Fixed Departure Batch Selector
              if (_hasFixedDepartures) ...[
                const Text(
                  'Select Fixed Departure Batch',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Choose one of the scheduled departure dates hosted for this experience.',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
                const SizedBox(height: 10),
                ...exp.fixedDepartureDates.map((batch) {
                  final isSelected = _selectedBatch?.id == batch.id && _selectedBatch?.date == batch.date;
                  final parsed = DateTime.tryParse(batch.date);
                  final formattedDate = parsed != null
                      ? DateFormat('EEE, dd MMM yyyy').format(parsed)
                      : batch.date;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedBatch = batch;
                          if (parsed != null) _selectedDate = parsed;
                          if (_travelersCount > _maxSelectableTravelers) {
                            _travelersCount = _maxSelectableTravelers;
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.travellerLightMint : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? AppColors.travellerForestDark : AppColors.cardBorder,
                            width: isSelected ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                              color: isSelected ? AppColors.travellerForestDark : AppColors.textMuted,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formattedDate,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.travellerForestDark),
                                  ),
                                  if (batch.batchLabel.isNotEmpty)
                                    Text(
                                      batch.batchLabel,
                                      style: const TextStyle(fontSize: 12, color: AppColors.textMain),
                                    ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Text(
                                '${batch.seatsAvailable} seats',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.brandGreen),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ] else ...[
                const Text('Select Experience Start Date', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      selectableDayPredicate: (day) => !_isDateBlocked(day),
                    );
                    if (picked != null) setState(() => _selectedDate = picked);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _isDateBlocked(_selectedDate) ? AppColors.brandRed : AppColors.cardBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month, color: AppColors.travellerForestDark),
                        const SizedBox(width: 12),
                        Text(DateFormat('EEEE, dd MMMM yyyy').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const Spacer(),
                        const Icon(Icons.edit, size: 18, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                ),
                if (exp.blockedDates.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Text(
                      _isDateBlocked(_selectedDate)
                          ? 'This date is unavailable (blocked by host). Please pick another date.'
                          : 'Note: Host unavailable dates are automatically disabled in the calendar.',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: _isDateBlocked(_selectedDate) ? FontWeight.bold : FontWeight.normal,
                        color: _isDateBlocked(_selectedDate) ? AppColors.brandRed : AppColors.textMuted,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 20),

              // Travelers Counter
              const Text('Number of Travelers', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    const Text('Travelers', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, color: AppColors.travellerForestDark),
                      onPressed: _travelersCount > 1 ? () => setState(() => _travelersCount--) : null,
                    ),
                    Text('$_travelersCount', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, color: AppColors.travellerForestDark),
                      onPressed: _travelersCount < _maxSelectableTravelers ? () => setState(() => _travelersCount++) : null,
                    ),
                  ],
                ),
              ),
              if (_maxSelectableTravelers > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    'Maximum group size: $_maxSelectableTravelers travelers',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ),
              const SizedBox(height: 20),

              // Special Requests
              const Text('Special Requests / Notes (Optional)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Mention dietary requirements, pickup points or special needs...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  fillColor: Colors.white,
                  filled: true,
                ),
              ),
              const SizedBox(height: 24),

              // Price Breakdown Card
              Card(
                color: AppColors.travellerLightMint,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('₹${pricePerPerson.toInt()} × $_travelersCount Travelers', style: const TextStyle(fontSize: 13, color: AppColors.textMain)),
                          Text('₹${totalPrice.toInt()}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Amount Payable', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                          Text('₹${totalPrice.toInt()}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Confirm Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleConfirmBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.travellerForestDark,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Confirm & Submit Booking Request', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
