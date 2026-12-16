import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/geo_data.dart';
import '../../models/experience_model.dart';
import '../../repositories/experience_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/spring_interactions.dart';
import '../../widgets/travel_pattern_background.dart';
import '../guide/guide_onboarding_screen.dart';
import '../login_screen.dart';
import 'experience_detail_modal.dart';
import 'traveller_notification_bell.dart';
import 'traveller_wishlist_tab.dart';

const List<String> exploreCategories = [
  'All',
  'Trek',
  'Cultural',
  'Offbeat',
  'Heritage',
  'Camping',
  'Adventure',
  'Wildlife & Nature',
  'Culinary',
  'Wellness',
];

final List<String> defaultWorldCountries = [
  'All Countries',
  'India', 'Nepal', 'Bhutan', 'Sri Lanka', 'Thailand', 'Indonesia', 'Vietnam', 'Japan',
  'Maldives', 'Malaysia', 'Singapore', 'Philippines', 'United Arab Emirates', 'Oman', 'Turkey',
  'Georgia', 'Armenia', 'Kyrgyzstan', 'Kazakhstan', 'Uzbekistan', 'Switzerland', 'Austria',
  'France', 'Italy', 'Spain', 'Portugal', 'Germany', 'United Kingdom', 'Ireland', 'Norway',
  'Sweden', 'Finland', 'Iceland', 'Greece', 'Croatia', 'United States', 'Canada', 'Australia',
  'New Zealand', 'Peru', 'South Africa', 'Kenya', 'Tanzania', 'Egypt', 'Morocco'
];

final Map<String, List<String>> defaultStatesByCountry = {
  'India': [
    'All States', 'Uttarakhand', 'Himachal Pradesh', 'Ladakh', 'Jammu & Kashmir', 'Sikkim',
    'Arunachal Pradesh', 'Meghalaya', 'Assam', 'Nagaland', 'Manipur', 'Mizoram', 'Tripura',
    'Kerala', 'Goa', 'Rajasthan', 'Maharashtra', 'Karnataka', 'Tamil Nadu', 'West Bengal'
  ],
  'Nepal': [
    'All Regions', 'Everest Region (Solukhumbu)', 'Annapurna Region (Kaski)', 'Langtang Region',
    'Mustang', 'Manaslu', 'Bagmati (Kathmandu)', 'Gandaki (Pokhara)'
  ],
  'Bhutan': [
    'All Regions', 'Paro Valley', 'Thimphu', 'Punakha', 'Bumthang', 'Haa Valley'
  ],
  'Sri Lanka': [
    'All Regions', 'Central Highlands (Ella)', 'Southern Coast (Galle)', 'Cultural Triangle'
  ],
};

const List<String> popularDestinations = [
  'All',
  'Nepal',
  'Uttarakhand',
  'Himachal Pradesh',
  'Ladakh',
  'Jammu & Kashmir',
  'Sikkim',
  'Arunachal Pradesh',
  'Meghalaya',
  'Assam',
  'Nagaland',
];

class ExploreHomeScreen extends StatefulWidget {
  const ExploreHomeScreen({super.key});

  @override
  State<ExploreHomeScreen> createState() => _ExploreHomeScreenState();
}

class _ExploreHomeScreenState extends State<ExploreHomeScreen> {
  final ExperienceRepository _expRepo = ExperienceRepository();
  final TextEditingController _searchController = TextEditingController();

  String _selectedCountry = 'All';
  String _selectedCategory = 'All';
  String _selectedState = 'All';
  String _selectedDestination = 'All';
  double _maxPrice = 500000;
  bool _filterDrawerOpen = false;

  late List<String> _countriesList;
  late List<String> _categoriesList;
  late Map<String, List<String>> _statesMap;

  @override
  void initState() {
    super.initState();
    _countriesList = List.from(defaultWorldCountries);
    _categoriesList = List.from(exploreCategories);
    _statesMap = Map.from(defaultStatesByCountry);
  }

  int get _activeFiltersCount {
    int count = 0;
    if (_selectedCategory != 'All') count++;
    if (_selectedState != 'All' && _selectedState != 'All Regions') count++;
    if (_selectedDestination != 'All') count++;
    if (_maxPrice < 500000) count++;
    return count;
  }

  void _resetAllFilters() {
    setState(() {
      _selectedCategory = 'All';
      _selectedState = 'All';
      _selectedDestination = 'All';
      _maxPrice = 500000;
      _searchController.clear();
      _filterDrawerOpen = false;
    });
  }

  void _showSearchAddPicker({
    required String title,
    required List<String> items,
    required String selectedItem,
    required Function(String) onSelect,
    required Function(String) onAddCustom,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = items.where((it) => it.toLowerCase().contains(query.toLowerCase())).toList();
            final isExact = items.any((it) => it.toLowerCase() == query.trim().toLowerCase());

            return Container(
              height: MediaQuery.of(context).size.height * 0.65,
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textMain)),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      autofocus: false,
                      onChanged: (val) => setSheetState(() => query = val),
                      decoration: InputDecoration(
                        hintText: 'Search or type new...',
                        prefixIcon: const Icon(Icons.search, size: 18),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  if (query.trim().isNotEmpty && !isExact)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: InkWell(
                        onTap: () {
                          final newCustom = query.trim();
                          onAddCustom(newCustom);
                          onSelect(newCustom);
                          Navigator.of(ctx).pop();
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.add_circle, color: Color(0xFF059669), size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '+ Add & save "$query" for future use',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: Color(0xFF065F46)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, idx) {
                        final item = filtered[idx];
                        final isSel = item == selectedItem;
                        return ListTile(
                          title: Text(item, style: TextStyle(fontWeight: isSel ? FontWeight.bold : FontWeight.normal, fontSize: 13.5)),
                          trailing: isSel ? const Icon(Icons.check, color: Color(0xFF059669), size: 18) : null,
                          onTap: () {
                            onSelect(item);
                            Navigator.of(ctx).pop();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showHostTripDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.hiking, color: Color(0xFF059669)),
              SizedBox(width: 8),
              Text(
                'Host a Trip with THE LOCALS',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textMain),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Lead travellers through your ancestral homeland, create authentic itineraries, and earn direct grassroots income.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.4),
              ),
              SizedBox(height: 14),
              Text(
                'Choose how you want to proceed:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMain),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted)),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF059669)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoginScreen(role: 'guide')),
                );
              },
              child: const Text('Sign In as Host', style: TextStyle(color: Color(0xFF059669), fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF059669),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GuideOnboardingScreen(initialStep: 0)),
                );
              },
              child: const Text('Register as Host', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.travellerForestDark,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/app_logo.png',
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'THE LOCALS',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2),
            ),
          ],
        ),
        actions: [
          StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, snapshot) {
              final user = snapshot.data;
              if (user == null) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen(role: 'traveller')),
                      );
                    },
                    icon: const Icon(Icons.login, size: 14),
                    label: const Text('Sign In', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                );
              }
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.favorite, color: Colors.redAccent, size: 20),
                    tooltip: 'My Wishlist',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TravellerWishlistTab()),
                      );
                    },
                  ),
                  TravellerNotificationBell(),
                  const SizedBox(width: 4),
                ],
              );
            },
          ),
          // Host a Trip Toggle / Direct Sign In Button (Requirement 10)
          TextButton.icon(
            onPressed: _showHostTripDialog,
            icon: const Icon(Icons.nature_people, color: Color(0xFF6EE7B7), size: 16),
            label: const Text(
              'Host a Trip',
              style: TextStyle(color: Color(0xFF6EE7B7), fontWeight: FontWeight.bold, fontSize: 12),
            ),
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: TravelPatternBackground(
        child: SingleChildScrollView(
          physics: bespokeBouncingScrollPhysics,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // HERO BANNER SECTION (Requirements 3 & 4 - Crystal clear mountain scenery, no green filter)
              Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const NetworkImage('https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=85'),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.45),
                      BlendMode.darken,
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badge: DISCOVER HIDDEN EXPERIENCES
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF6EE7B7).withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, color: Color(0xFF6EE7B7), size: 12),
                          SizedBox(width: 5),
                          Text(
                            'DISCOVER HIDDEN EXPERIENCES',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF6EE7B7),
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Title
                    const Text(
                      "What's your next story?",
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Subtitle: Book curated, immersive experiences and intimate journeys led by verified local hosts
                    const Text(
                      'Book curated, immersive experiences and intimate journeys led by verified local hosts',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white70,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // SEARCH BAR (Requirement 4: placeholder "Search by experiences or location")
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children: [
                                const Icon(Icons.search, color: Colors.white70, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (_) => setState(() {}),
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    decoration: InputDecoration(
                                      hintText: 'Search by experiences or location',
                                      hintStyle: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.55),
                                        fontSize: 13,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),
                                if (_searchController.text.isNotEmpty)
                                  GestureDetector(
                                    onTap: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                    child: const Icon(Icons.close, color: Colors.white70, size: 16),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Filters Toggle Button
                        SpringTapFeedback(
                          onTap: () => setState(() => _filterDrawerOpen = !_filterDrawerOpen),
                          scaleDown: 0.94,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                            decoration: BoxDecoration(
                              color: (_activeFiltersCount > 0 || _filterDrawerOpen)
                                  ? AppColors.travellerSoftMint
                                  : Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: (_activeFiltersCount > 0 || _filterDrawerOpen)
                                    ? AppColors.travellerSoftMint
                                    : Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.tune,
                                  size: 16,
                                  color: (_activeFiltersCount > 0 || _filterDrawerOpen)
                                      ? AppColors.travellerForestDark
                                      : Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _activeFiltersCount > 0 ? 'Filters ($_activeFiltersCount)' : 'Filters',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: (_activeFiltersCount > 0 || _filterDrawerOpen)
                                        ? AppColors.travellerForestDark
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Filter Drawer (Requirement 4: Max price, state/territory, destinations dropdown, category dropdown)
                    if (_filterDrawerOpen) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. Max Price Slider
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('MAX PRICE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                                Text(_maxPrice >= 500000 ? 'Any Price' : '₹${_maxPrice.toInt()}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark)),
                              ],
                            ),
                            Slider(
                              value: _maxPrice,
                              min: 1000,
                              max: 500000,
                              divisions: 100,
                              activeColor: AppColors.travellerForestDark,
                              onChanged: (v) => setState(() => _maxPrice = v),
                            ),
                            const SizedBox(height: 8),

                            // 2. State / Territory Dropdown
                            const Text('STATE / TERRITORY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedState,
                              isDense: true,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              items: ['All', ...indianStatesAndUTs, 'Nepal', 'Bhutan'].map((st) {
                                return DropdownMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 12)));
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedState = v ?? 'All'),
                            ),
                            const SizedBox(height: 10),

                            // 3. Destinations Dropdown (Requirement 4)
                            const Text('DESTINATIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedDestination,
                              isDense: true,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              items: popularDestinations.map((dst) {
                                return DropdownMenuItem(value: dst, child: Text(dst, style: const TextStyle(fontSize: 12)));
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedDestination = v ?? 'All'),
                            ),
                            const SizedBox(height: 10),

                            // 4. Category Dropdown (Requirement 4)
                            const Text('CATEGORY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                            const SizedBox(height: 4),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedCategory,
                              isDense: true,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              items: exploreCategories.map((cat) {
                                return DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 12)));
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedCategory = v ?? 'All'),
                            ),
                            const SizedBox(height: 12),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: _resetAllFilters,
                                  child: const Text('Reset All', style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.travellerForestDark,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  ),
                                  onPressed: () => setState(() => _filterDrawerOpen = false),
                                  child: const Text('Close Filters', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    // POPULAR DESTINATIONS: Country + State + Quick Pills
                    Row(
                      children: const [
                        Text(
                          'POPULAR DESTINATIONS:',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white70,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        physics: bespokeBouncingScrollPhysics,
                        children: [
                          // 1. Country Picker Pill (Search & Add)
                          GestureDetector(
                            onTap: () {
                              _showSearchAddPicker(
                                title: 'Select or Add Country',
                                items: _countriesList,
                                selectedItem: _selectedCountry == 'All' ? 'All Countries' : _selectedCountry,
                                onSelect: (val) {
                                  setState(() {
                                    _selectedCountry = (val == 'All Countries') ? 'All' : val;
                                    _selectedState = 'All';
                                  });
                                },
                                onAddCustom: (newCountry) {
                                  setState(() {
                                    if (!_countriesList.contains(newCountry)) {
                                      _countriesList.insert(1, newCountry);
                                    }
                                  });
                                },
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: _selectedCountry != 'All' ? AppColors.travellerSoftMint : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.public, size: 14, color: _selectedCountry != 'All' ? AppColors.travellerForestDark : AppColors.textMain),
                                  const SizedBox(width: 4),
                                  Text(
                                    _selectedCountry == 'All' ? 'Country' : _selectedCountry,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _selectedCountry != 'All' ? AppColors.travellerForestDark : AppColors.textMain,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.keyboard_arrow_down, size: 14, color: AppColors.textMuted),
                                ],
                              ),
                            ),
                          ),

                          // 2. State Picker Pill (Search & Add following Country)
                          GestureDetector(
                            onTap: () {
                              final list = _statesMap[_selectedCountry] ?? _statesMap['India'] ?? [];
                              _showSearchAddPicker(
                                title: 'Select or Add State / Region',
                                items: ['All States', ...list],
                                selectedItem: _selectedState == 'All' ? 'All States' : _selectedState,
                                onSelect: (val) {
                                  setState(() {
                                    _selectedState = (val == 'All States' || val == 'All Regions') ? 'All' : val;
                                  });
                                },
                                onAddCustom: (newState) {
                                  setState(() {
                                    final currentList = _statesMap[_selectedCountry] ?? [];
                                    if (!currentList.contains(newState)) {
                                      currentList.insert(0, newState);
                                      _statesMap[_selectedCountry] = currentList;
                                    }
                                  });
                                },
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: _selectedState != 'All' ? AppColors.travellerSoftMint : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.location_on, size: 14, color: _selectedState != 'All' ? AppColors.travellerForestDark : AppColors.textMain),
                                  const SizedBox(width: 4),
                                  Text(
                                    _selectedState == 'All' ? 'State' : _selectedState,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _selectedState != 'All' ? AppColors.travellerForestDark : AppColors.textMain,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.keyboard_arrow_down, size: 14, color: AppColors.textMuted),
                                ],
                              ),
                            ),
                          ),

                          // Quick Destination Pills (Without 'All' section)
                          ...popularDestinations.where((d) => d != 'All').map((dest) {
                            final isSel = _selectedDestination == dest;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: SpringTapFeedback(
                                scaleDown: 0.94,
                                onTap: () {
                                  setState(() {
                                    if (_selectedDestination == dest) {
                                      _selectedDestination = 'All';
                                      _selectedState = 'All';
                                    } else {
                                      _selectedDestination = dest;
                                      _selectedState = dest;
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: isSel ? AppColors.travellerSoftMint : Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSel ? AppColors.travellerSoftMint : Colors.white,
                                      width: 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.1),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    dest,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isSel ? AppColors.travellerForestDark : AppColors.textMain,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // CATEGORY Section with Search & Add
                    Row(
                      children: [
                        const Text(
                          'CATEGORY:',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white70,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            _showSearchAddPicker(
                              title: 'Select or Add Category',
                              items: _categoriesList,
                              selectedItem: _selectedCategory,
                              onSelect: (val) {
                                setState(() => _selectedCategory = val);
                              },
                              onAddCustom: (newCat) {
                                setState(() {
                                  if (!_categoriesList.contains(newCat)) {
                                    _categoriesList.add(newCat);
                                  }
                                });
                              },
                            );
                          },
                          child: Container(
                            height: 32,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.local_offer, size: 14, color: AppColors.travellerForestDark),
                                const SizedBox(width: 4),
                                Text(
                                  _selectedCategory == 'All' ? 'All Categories' : _selectedCategory,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.travellerForestDark,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.travellerForestDark),
                              ],
                            ),
                          ),
                        ),
                        if (_selectedCategory != 'All') ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => setState(() => _selectedCategory = 'All'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.redAccent.withValues(alpha: 0.5)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.close, size: 12, color: Colors.white),
                                  SizedBox(width: 2),
                                  Text(
                                    'Reset',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // EXPERIENCES SECTION (Change 1: Featured & All Experiences)
              StreamBuilder<List<ExperienceModel>>(
                stream: _expRepo.getApprovedExperiencesStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator(color: AppColors.travellerForestDark)),
                    );
                  }

                  final allExp = snapshot.data ?? [];

                  // Filter logic
                  var filtered = allExp.where((exp) {
                    if (_selectedCategory != 'All') {
                      final cat = _selectedCategory.toLowerCase();
                      final expCat = exp.category.toLowerCase();
                      final matches = (expCat == cat) || (cat == 'adventure' && expCat == 'expedition');
                      if (!matches) return false;
                    }
                    if (_selectedCountry != 'All' && _selectedCountry != 'All Countries') {
                      final c = _selectedCountry.toLowerCase();
                      if (!exp.country.toLowerCase().contains(c) && !exp.city.toLowerCase().contains(c) && !exp.state.toLowerCase().contains(c)) {
                        return false;
                      }
                    }
                    if (_selectedState != 'All' && _selectedState != 'All States' && _selectedState != 'All Regions') {
                      final s = _selectedState.toLowerCase();
                      if (!exp.state.toLowerCase().contains(s) && !exp.city.toLowerCase().contains(s) && !exp.title.toLowerCase().contains(s)) {
                        return false;
                      }
                    }
                    if (_selectedDestination != 'All') {
                      final d = _selectedDestination.toLowerCase();
                      if (!exp.title.toLowerCase().contains(d) &&
                          !exp.city.toLowerCase().contains(d) &&
                          !exp.state.toLowerCase().contains(d)) {
                        return false;
                      }
                    }
                    if (_maxPrice < 500000 && exp.price > _maxPrice) {
                      return false;
                    }
                    if (_searchController.text.trim().isNotEmpty) {
                      final q = _searchController.text.trim().toLowerCase();
                      if (!exp.title.toLowerCase().contains(q) &&
                          !exp.city.toLowerCase().contains(q) &&
                          !exp.state.toLowerCase().contains(q) &&
                          !exp.guideName.toLowerCase().contains(q) &&
                          !exp.description.toLowerCase().contains(q)) {
                        return false;
                      }
                    }
                    return true;
                  }).toList();

                  final isDefaultView = _searchController.text.isEmpty && _selectedCategory == 'All' && _selectedDestination == 'All';
                  final featuredList = isDefaultView
                      ? (filtered.where((e) => e.guideRating >= 4.5).isNotEmpty
                          ? filtered.where((e) => e.guideRating >= 4.5).take(4).toList()
                          : filtered.take(3).toList())
                      : <ExperienceModel>[];

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.explore_off_outlined, size: 48, color: AppColors.textMuted),
                            const SizedBox(height: 12),
                            const Text(
                              'No Experiences Found',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textMain),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'We couldn\'t find any experiences matching your criteria. Try adjusting your search or filters.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _resetAllFilters,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.travellerForestDark,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: const Text('Clear All Filters', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (featuredList.isNotEmpty) ...[
                        _buildFeaturedExperiencesSection(featuredList),
                        const SizedBox(height: 8),
                      ],
                      _buildAllExperiencesSection(filtered),
                    ],
                  );
                },
              ),

              // WHY CHOOSE THE LOCALS (Mint theme - no black)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE6F4EA), Color(0xFFD1FAE5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF059669).withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF059669).withValues(alpha: 0.3)),
                      ),
                      child: const Text(
                        'WHY CHOOSE THE LOCALS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF065F46),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Conscious Exploration Led by Native Voices',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF064E3B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'We are not a mass-commercial travel agency. Here is why our project is fundamentally different:',
                      style: TextStyle(fontSize: 12, color: Color(0xFF047857), height: 1.35),
                    ),
                    const SizedBox(height: 16),

                    _buildWhyChoosePoint(
                      num: '1',
                      title: '100% Native & Verified Local Hosts',
                      desc: 'Every experience is led by born-and-raised indigenous local residents, certified local hosts, and elder storytellers. Never outsourced city contractors.',
                      badgeColor: const Color(0xFF059669),
                    ),
                    const SizedBox(height: 12),

                    _buildWhyChoosePoint(
                      num: '2',
                      title: 'Intimate Micro-Groups & Slow Travel',
                      desc: 'Strict caps of 2 to 8 explorers ensure deep immersion, respectful footprint on fragile ecosystems, and meaningful relationships with host families.',
                      badgeColor: const Color(0xFF0284C7),
                    ),
                    const SizedBox(height: 12),

                    _buildWhyChoosePoint(
                      num: '3',
                      title: 'Direct Grassroots Economic Impact',
                      desc: 'Over 85% of experience payments stay directly inside remote local communities with homestay cooks, porters, and artisan families, keeping villages alive.',
                      badgeColor: const Color(0xFFD97706),
                    ),
                    const SizedBox(height: 12),

                    _buildWhyChoosePoint(
                      num: '4',
                      title: 'Uncommercialized Secret Trails',
                      desc: 'Escape mass-tourism crowds. Discover hidden sacred ridges, ancestral forager paths, forgotten monastic valleys, and authentic harvest festivals.',
                      badgeColor: const Color(0xFFE11D48),
                    ),
                    const SizedBox(height: 16),

                    // Brand Pillars Banner (Requirement 7)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Color(0xFFA7F3D0))),
                      ),
                      child: const Text(
                        'Locals ★ Offbeat ★ Immersive ★ Slow and Sustainable',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF065F46),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // BOTTOM FOOTER SECTION (Requirement 8)
              Container(
                color: const Color(0xFF0F172A),
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'THE LOCALS',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Curated experiences led by verified indigenous hosts.',
                      style: TextStyle(fontSize: 12, color: Colors.white60),
                    ),
                    const SizedBox(height: 20),

                    // Famous Best Experiences (Change 1)
                    const Text(
                      'MOST POPULAR EXPERIENCES',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF6EE7B7), letterSpacing: 1.0),
                    ),
                    const SizedBox(height: 10),

                    _buildFamousExperienceItem('Roopkund Mystery Lake Experience', 'Uttarakhand · 8 Days', '₹18,500'),
                    _buildFamousExperienceItem('Chadar Frozen River Trek', 'Zanskar, Ladakh · 9 Days', '₹28,000'),
                    _buildFamousExperienceItem('Dzukou Valley & Hornbill Trail', 'Nagaland · 6 Days', '₹16,200'),
                    _buildFamousExperienceItem('Markha Valley Wildlife Trail', 'Hemis, Ladakh · 7 Days', '₹19,800'),

                    const SizedBox(height: 20),
                    const Divider(color: Colors.white12),
                    const SizedBox(height: 12),

                    // Contact Us Email (Requirement 8)
                    Row(
                      children: const [
                        Icon(Icons.email_outlined, color: Color(0xFF6EE7B7), size: 16),
                        SizedBox(width: 8),
                        Text(
                          'Contact Us: support@thelocals.in',
                          style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '© 2026 THE LOCALS. All rights reserved.',
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedExperiencesSection(List<ExperienceModel> exps) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: Color(0xFFD97706), size: 18),
              const SizedBox(width: 6),
              const Text(
                'Featured Experiences',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Text(
                  'Curated',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Handpicked journeys and top-rated trails led by verified local hosts',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: exps.length,
            itemBuilder: (context, idx) {
              final exp = exps[idx];
              return _CompactExperienceCard(
                experience: exp,
                onTap: () => ExperienceDetailModal.show(context, exp),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAllExperiencesSection(List<ExperienceModel> exps) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'All Experiences',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.travellerLightMint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${exps.length}',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.travellerForestDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Authentic journeys hosted by verified local hosts across the globe',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: exps.length,
            itemBuilder: (context, idx) {
              final exp = exps[idx];
              return _CompactExperienceCard(
                experience: exp,
                onTap: () => ExperienceDetailModal.show(context, exp),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWhyChoosePoint({
    required String num,
    required String title,
    required String desc,
    required Color badgeColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: badgeColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: badgeColor.withValues(alpha: 0.15),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            num,
            style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF064E3B)),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(fontSize: 12, color: Color(0xFF1F2937), height: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFamousExperienceItem(String title, String subtitle, String price) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 11)),
              ],
            ),
          ),
          Text(price, style: const TextStyle(color: Color(0xFF6EE7B7), fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}

class _CompactExperienceCard extends StatelessWidget {
  final ExperienceModel experience;
  final VoidCallback onTap;

  const _CompactExperienceCard({
    required this.experience,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final coverImage = experience.images.isNotEmpty
        ? experience.images.first
        : 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=600&q=80';

    return SpringCard(
      onTap: onTap,
      scaleDown: 0.98,
      borderRadius: 16,
      margin: const EdgeInsets.only(bottom: 12),
      border: Border.all(
        color: AppColors.cardBorder.withValues(alpha: 0.7),
        width: 1,
      ),
      child: Container(
        height: 125,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Left thumbnail image
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
              child: Stack(
                children: [
                  CachedNetworkImage(
                    imageUrl: coverImage,
                    width: 120,
                    height: 125,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 120,
                      height: 125,
                      color: Colors.grey.shade200,
                      child: const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.travellerForestDark),
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 120,
                      height: 125,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.broken_image, color: Colors.grey),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        experience.category,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Right details
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 12, color: AppColors.travellerForestDark),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                '${experience.city}, ${experience.state}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.travellerForestDark,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.star, size: 11, color: Colors.amber),
                                  const SizedBox(width: 2),
                                  Text(
                                    experience.guideRating > 0 ? experience.guideRating.toStringAsFixed(1) : '5.0',
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.black87),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          experience.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textMain,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.schedule, size: 12, color: AppColors.textMuted),
                            const SizedBox(width: 3),
                            Text(
                              '${experience.durationDays} ${experience.durationDays == 1 ? "Day" : "Days"}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                        Text(
                          '₹${experience.price.toInt()}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.travellerForestDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
