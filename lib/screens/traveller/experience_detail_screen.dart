import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/experience_model.dart';
import '../../models/wishlist_model.dart';
import '../../models/review_model.dart';
import '../../repositories/wishlist_repository.dart';
import '../../repositories/review_repository.dart';
import '../../theme/app_colors.dart';
import '../../utils/map_helper.dart';
import '../../widgets/spring_interactions.dart';
import 'booking_screen.dart';

class ExperienceDetailScreen extends StatefulWidget {
  final ExperienceModel experience;

  const ExperienceDetailScreen({super.key, required this.experience});

  @override
  State<ExperienceDetailScreen> createState() => _ExperienceDetailScreenState();
}

class _ExperienceDetailScreenState extends State<ExperienceDetailScreen> {
  int _currentImageIdx = 0;

  ExperienceModel get exp => widget.experience;

  @override
  Widget build(BuildContext context) {
    final imagesList = exp.images.isNotEmpty ? exp.images : ['https://images.unsplash.com/photo-1506744038136-46273834b3fb'];

    return Scaffold(
      backgroundColor: AppColors.bgLight,
      body: CustomScrollView(
        physics: bespokeBouncingScrollPhysics,
        slivers: [
          // Hero Image Header
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppColors.travellerForestDark,
            leading: CircleAvatar(
              backgroundColor: Colors.black45,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            actions: [
              Builder(builder: (context) {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null) return const SizedBox.shrink();
                final wishlistRepo = WishlistRepository();

                return StreamBuilder<bool>(
                  stream: wishlistRepo.isWishlistedStream(user.uid, exp.id),
                  builder: (context, snapshot) {
                    final isSaved = snapshot.data ?? false;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12.0),
                      child: CircleAvatar(
                        backgroundColor: Colors.black45,
                        child: IconButton(
                          icon: Icon(
                            isSaved ? Icons.favorite : Icons.favorite_border,
                            color: isSaved ? Colors.red : Colors.white,
                          ),
                          onPressed: () async {
                            final wishItem = WishlistModel(
                              userId: user.uid,
                              experienceId: exp.id,
                              experienceTitle: exp.title,
                              location: exp.city.isNotEmpty ? exp.city : exp.state,
                              price: exp.price,
                              rating: exp.guideRating,
                              category: exp.category,
                              imageUrl: exp.images.isNotEmpty ? exp.images.first : '',
                            );
                            await wishlistRepo.toggleWishlist(user.uid, wishItem);
                          },
                        ),
                      ),
                    );
                  },
                );
              }),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: imagesList.length,
                    onPageChanged: (idx) => setState(() => _currentImageIdx = idx),
                    itemBuilder: (context, idx) {
                      final imgUrl = imagesList[idx];
                      final cachedImg = CachedNetworkImage(
                        imageUrl: imgUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: AppColors.travellerForestDark,
                          child: const Center(
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, _, _) => Container(
                          color: AppColors.travellerForestDark,
                          child: const Icon(Icons.image, size: 64, color: Colors.white54),
                        ),
                      );

                      return cachedImg;
                    },
                  ),
                  if (imagesList.length > 1)
                    Positioned(
                      bottom: 12,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_currentImageIdx + 1} / ${imagesList.length}',
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Content Details Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category & Location Tag
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.headerNavy,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          exp.category.toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.location_on, size: 14, color: AppColors.brandOrange),
                      const SizedBox(width: 4),
                      Text(
                        '${exp.city}, ${exp.state}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ).staggeredEntrance(index: 1),
                  const SizedBox(height: 10),

                  // Title
                  Text(
                    exp.title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark),
                  ).staggeredEntrance(index: 2),
                  const SizedBox(height: 16),

                  // Guide Info Banner
                  SpringCard(
                    padding: const EdgeInsets.all(12.0),
                    borderRadius: 14,
                    border: Border.all(color: AppColors.cardBorder.withValues(alpha: 0.6)),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.travellerForestDark,
                          child: Text(
                            exp.guideName.isNotEmpty ? exp.guideName[0].toUpperCase() : 'G',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                exp.guideName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Verified Local Host · ${exp.guideExperienceYears} Yrs Exp',
                                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.verified, color: AppColors.brandGreen, size: 20),
                      ],
                    ),
                  ).staggeredEntrance(index: 3),
                  const SizedBox(height: 16),

                  // Quick Stats Row
                  Row(
                    children: [
                      _StatChip(icon: Icons.calendar_month, label: '${exp.durationDays} Days / ${exp.durationNights} Nights'),
                      const SizedBox(width: 8),
                      _StatChip(icon: Icons.group, label: 'Max ${exp.maxGroupSize} People'),
                    ],
                  ).staggeredEntrance(index: 4),
                  const SizedBox(height: 14),

                  // Tiered Package Rates (Item 6)
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.payments_outlined, size: 16, color: AppColors.travellerForestDark),
                              SizedBox(width: 6),
                              Text('Group Size Rates (₹ / Person)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.travellerForestDark)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _TierRatePill(label: '1 Pax (Solo)', price: exp.getPriceForGuests(1)),
                              const SizedBox(width: 6),
                              _TierRatePill(label: '2 Pax', price: exp.getPriceForGuests(2)),
                              const SizedBox(width: 6),
                              _TierRatePill(label: '3–6 Pax', price: exp.getPriceForGuests(4)),
                              const SizedBox(width: 6),
                              _TierRatePill(label: '6+ Pax', price: exp.getPriceForGuests(8)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Scheduled Fixed Departure Dates (when host set fixed batches)
                  if (exp.departureType == 'fixed' && exp.fixedDepartureDates.isNotEmpty) ...[
                    Card(
                      elevation: 0,
                      color: const Color(0xFFF0FDF4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFBBF7D0)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.event_available, size: 16, color: AppColors.travellerForestDark),
                                SizedBox(width: 6),
                                Text(
                                  'Scheduled Fixed Departure Batches',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.travellerForestDark),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: exp.fixedDepartureDates.map((batch) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFF86EFAC)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        batch.date,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.travellerForestDark),
                                      ),
                                      if (batch.batchLabel.isNotEmpty)
                                        Text(
                                          batch.batchLabel,
                                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                        ),
                                      Text(
                                        'Up to ${batch.seatsAvailable} seats',
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.brandGreen),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Overview Description
                  const Text('Overview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                  const SizedBox(height: 8),
                  Text(
                    exp.description.isNotEmpty ? exp.description : 'Explore authentic local sights and unmissable spots with expert local guidance.',
                    style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMain),
                  ),
                  const SizedBox(height: 24),

                  // Official Itinerary Brochure (PDF)
                  if (exp.pdfUrl.isNotEmpty) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF064E3B), Color(0xFF0F172A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 4)),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text('OFFICIAL VERIFIED ITINERARY', style: TextStyle(color: Color(0xFF6EE7B7), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            exp.pdfName.isNotEmpty ? exp.pdfName : 'Full Itinerary Brochure (PDF)',
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Contains complete day-by-day plan, inclusions, exclusions, packing checklist, room sharing rates, and rules.',
                            style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.35),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final uri = Uri.parse(exp.pdfUrl);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                                }
                              },
                              icon: const Icon(Icons.picture_as_pdf, size: 16),
                              label: const Text('View / Download PDF Itinerary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Day-by-Day Itinerary Accordions
                  if (exp.days.isNotEmpty) ...[
                    const Text('Day-by-Day Itinerary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                    const SizedBox(height: 12),
                    ...exp.days.map((day) => _DayAccordionCard(day: day)),
                    const SizedBox(height: 24),
                  ],

                  // Inclusions & Exclusions
                  if (exp.inclusions.isNotEmpty || exp.exclusions.isNotEmpty) ...[
                    const Text('Inclusions & Exclusions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (exp.inclusions.isNotEmpty) ...[
                              const Text('INCLUDED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.brandGreen)),
                              const SizedBox(height: 6),
                              ...exp.inclusions.map((inc) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.check_circle, size: 14, color: AppColors.brandGreen),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(inc, style: const TextStyle(fontSize: 12))),
                                      ],
                                    ),
                                  )),
                              const SizedBox(height: 12),
                            ],
                            if (exp.exclusions.isNotEmpty) ...[
                              const Text('EXCLUDED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.brandRed)),
                              const SizedBox(height: 6),
                              ...exp.exclusions.map((exc) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.cancel, size: 14, color: AppColors.brandRed),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(exc, style: const TextStyle(fontSize: 12))),
                                      ],
                                    ),
                                  )),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Things To Carry
                  if (exp.thingsToCarry.isNotEmpty) ...[
                    const Text('Things to Pack & Carry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: exp.thingsToCarry
                              .map((item) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.backpack, size: 16, color: AppColors.travellerForestDark),
                                        const SizedBox(width: 10),
                                        Expanded(child: Text(item, style: const TextStyle(fontSize: 13))),
                                      ],
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Important Trip Information
                  if (exp.meetingPoint.isNotEmpty || exp.fitnessLevel.isNotEmpty || exp.permitsRequired.isNotEmpty) ...[
                    const Text('Essential Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Column(
                          children: [
                            if (exp.meetingPoint.isNotEmpty) ...[
                              _MetaInfoRow(icon: Icons.place, title: 'Meeting Point / Pickup Spot', detail: exp.meetingPoint),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () => MapHelper.openMap(
                                  context,
                                  query: exp.meetingPoint,
                                  title: exp.title,
                                  customUrl: exp.meetingPointMapsUrl,
                                ),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: AppColors.travellerLightMint,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.travellerForestDark.withAlpha(50)),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.directions, size: 18, color: AppColors.travellerForestDark),
                                      SizedBox(width: 8),
                                      Text(
                                        MapHelper.openDirectionsLabel,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (exp.fitnessLevel.isNotEmpty)
                              _MetaInfoRow(icon: Icons.fitness_center, title: 'Fitness Level', detail: exp.fitnessLevel),
                            if (exp.permitsRequired.isNotEmpty)
                              _MetaInfoRow(icon: Icons.description, title: 'Permits Required', detail: exp.permitsRequired),
                            if (exp.cancellationPolicy.isNotEmpty)
                              _MetaInfoRow(icon: Icons.policy, title: 'Cancellation Policy', detail: exp.cancellationPolicy),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Cancellation Policy & Host Terms (Item 2)
                  const Text('Cancellation Policy & Host Terms', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.shield_outlined, size: 20, color: AppColors.travellerForestDark),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              exp.cancellationPolicy.isNotEmpty 
                                  ? exp.cancellationPolicy 
                                  : 'Standard Cancellation Policy:\n• Full refund up to 7 days before experience start date.\n• 50% refund between 3 to 6 days prior to departure.\n• Non-refundable within 48 hours as local logistics and stays are committed.\n• Weather and safety: In case of extreme road or trail closures, alternative dates or full travel credit vouchers will be provided.',
                              style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMain),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Terms & Conditions
                  if (exp.termsAndConditions.isNotEmpty) ...[
                    const Text('Terms & Conditions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.gavel, size: 20, color: AppColors.travellerForestDark),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                exp.termsAndConditions,
                                style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMain),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Customer Reviews & Ratings
                  const Text('Traveller Reviews', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                  const SizedBox(height: 12),
                  _ReviewsSection(experienceId: exp.id),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),

      // Sticky Bottom Booking Bar (Unified single bar, not split)
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: AppColors.cardBorder.withValues(alpha: 0.7)),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: BouncingButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BookingScreen(experience: exp),
                ),
              );
            },
            backgroundColor: AppColors.travellerForestDark,
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL PRICE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.75),
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₹${exp.price.toInt()} / person',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white30, width: 0.8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Book Journey Now',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.white),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.travellerLightMint,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.travellerForestDark.withAlpha(25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: AppColors.travellerForestDark),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.travellerForestDark),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayAccordionCard extends StatelessWidget {
  final ItineraryDay day;

  const _DayAccordionCard({required this.day});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        title: Text('Day ${day.dayNumber}: ${day.dayTitle}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: day.accommodation.isNotEmpty
            ? Text('Stay: ${day.accommodation}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted))
            : null,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!day.hasOvernightStay) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFFE082)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.wb_sunny_outlined, size: 14, color: Color(0xFFE65100)),
                        SizedBox(width: 6),
                        Text(
                          'Day Trip / In-Transit (No Overnight Stay)',
                          style: TextStyle(fontSize: 11, color: Color(0xFFE65100), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else if (day.accommodation.isNotEmpty || day.accommodationMapsUrl.isNotEmpty) ...[
                  InkWell(
                    onTap: () => MapHelper.openMap(
                      context,
                      query: day.accommodation,
                      title: day.dayTitle,
                      customUrl: day.accommodationMapsUrl,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.skyBlue,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.hotel, size: 16, color: AppColors.headerNavy),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Stay: "${day.accommodation.isNotEmpty ? day.accommodation : 'Lodging'}" · Open in Maps 🗺️',
                              style: const TextStyle(fontSize: 11, color: AppColors.headerNavy, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.open_in_new, size: 13, color: AppColors.headerNavy),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (day.dayDescription.trim().isNotEmpty) ...[
                  Text(
                    day.dayDescription.trim(),
                    style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMain),
                  ),
                  if (day.activities.isNotEmpty) const SizedBox(height: 10),
                ],
                ...day.activities.map((act) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.headerNavy, borderRadius: BorderRadius.circular(4)),
                            child: Text(act.time, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(act.activityTitle, style: const TextStyle(fontSize: 12))),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaInfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;

  const _MetaInfoRow({required this.icon, required this.title, required this.detail});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.travellerForestDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(detail, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textMain)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final String experienceId;

  const _ReviewsSection({required this.experienceId});

  @override
  Widget build(BuildContext context) {
    final reviewRepo = ReviewRepository();

    return StreamBuilder<List<ReviewModel>>(
      stream: reviewRepo.getReviewsForExperienceStream(experienceId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)));
        }

        final reviews = snapshot.data ?? [];
        if (reviews.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: const [
                  Icon(Icons.rate_review_outlined, color: AppColors.textMuted),
                  SizedBox(width: 12),
                  Text('No reviews yet. Be the first to share your journey!', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ],
              ),
            ),
          );
        }

        return Column(
          children: reviews.map((rev) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.travellerForestDark,
                          child: Text(
                            rev.travellerName.isNotEmpty ? rev.travellerName[0].toUpperCase() : 'U',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(rev.travellerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const Spacer(),
                        Row(
                          children: List.generate(
                            5,
                            (idx) => Icon(
                              idx < rev.rating ? Icons.star : Icons.star_border,
                              size: 14,
                              color: Colors.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (rev.comment.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(rev.comment, style: const TextStyle(fontSize: 12, color: AppColors.textMain, height: 1.4)),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _TierRatePill extends StatelessWidget {
  final String label;
  final double price;

  const _TierRatePill({required this.label, required this.price});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.bgLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: Colors.grey.shade600), textAlign: TextAlign.center),
            const SizedBox(height: 2),
            Text('₹${price.toInt()}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
          ],
        ),
      ),
    );
  }
}
