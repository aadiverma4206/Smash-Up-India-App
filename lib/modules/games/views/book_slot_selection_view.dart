import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/config/env_config.dart';
import '../../../core/widgets/app_shimmer.dart';
import '../../../data/models/court_model.dart';
import '../controllers/create_game_controller.dart';

class BookSlotSelectionView extends StatefulWidget {
  const BookSlotSelectionView({super.key});

  @override
  State<BookSlotSelectionView> createState() => _BookSlotSelectionViewState();
}

class _BookSlotSelectionViewState extends State<BookSlotSelectionView> {
  late final CreateGameController controller;
  bool _isDescriptionExpanded = false;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<CreateGameController>()) {
      controller = Get.find<CreateGameController>();
    } else {
      controller = Get.put(CreateGameController(), permanent: true);
    }
    controller.fetchFreshCourtsForBooking();
  }

  Future<void> _openMaps() async {
    final Uri url = Uri.parse(EnvConfig.courtMapsDirectionUrl);
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        await launchUrl(url, mode: LaunchMode.platformDefault);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const tealColor = Color(0xFF00A88F);

    final heroCoverImage = isDark
        ? 'assets/images/Home_page/dark.webp'
        : 'assets/images/Home_page/light.webp';

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // 1. COLLAPSIBLE TOP HERO SLIVER APP BAR
            SliverAppBar(
              expandedHeight: 220,
              pinned: true,
              elevation: 0,
              backgroundColor: isDark
                  ? const Color(0xFF0F172A)
                  : Theme.of(context).scaffoldBackgroundColor,
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                ),
                onPressed: () => Get.back(),
              ),
              actions: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.share_outlined,
                        color: Colors.white, size: 18),
                  ),
                  onPressed: () {
                    Get.snackbar(
                        'Share Venue', 'Venue details copied to clipboard!',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: tealColor,
                        colorText: Colors.white);
                  },
                ),
                const SizedBox(width: 8),
              ],
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 56, bottom: 14),
                title: LayoutBuilder(
                  builder: (context, constraints) {
                    final isCollapsed = constraints.maxHeight <=
                        kToolbarHeight +
                            MediaQuery.of(context).padding.top +
                            10;
                    return isCollapsed
                        ? Text(
                            'Smash Up India | Raipur',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : const SizedBox.shrink();
                  },
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      heroCoverImage,
                      width: double.infinity,
                      height: 220,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: isDark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFF02473D),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.60),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.40),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    // Bottom Left: "H Exclusive" Yellow Tag
                    Positioned(
                      bottom: 12,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAB308),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text('H',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    color: Color(0xFF0F172A))),
                            SizedBox(width: 4),
                            Text(
                              'Exclusive',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Bottom Right: Image Counter Badge ("1/7")
                    Positioned(
                      bottom: 12,
                      right: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '1/7',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. MAIN SCROLLABLE CONTENT SLIVER
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. VENUE TITLE & RATING & OFFER BAR
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                'Smash Up India | Raipur',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Text('4.8',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12)),
                                  SizedBox(width: 3),
                                  Icon(Icons.star_rounded,
                                      color: Color(0xFFEAB308), size: 14),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: const [
                                HugeIcon(
                                  icon: HugeIcons.strokeRoundedTrophy,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                HugeIcon(
                                  icon: HugeIcons.strokeRoundedTrophy,
                                  color: AppColors.primary,
                                  size: 18,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  '+ 1',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: tealColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: tealColor.withValues(alpha: 0.5),
                                        style: BorderStyle.solid,
                                        width: 1),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Text('%',
                                          style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: tealColor)),
                                      SizedBox(width: 4),
                                      Text(
                                        '10% OFF',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: tealColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Equipment Rental',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: tealColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 24, thickness: 1),

                  // 3. "BOOK A SLOT" SECTION WITH 3D SKELETON LOADING
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Book a Slot',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildBookSlotGrid(context, controller, tealColor),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 4. "DESCRIPTION" SECTION
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Description',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              color: context.textSecondary,
                            ),
                            children: [
                              TextSpan(
                                text: _isDescriptionExpanded
                                    ? 'Smash Up India, Raipur\'s premier Smash Up India venue for players of all skill levels. Designed for players who value performance and comfort with professional lighting, FIFA standard turf quality, and dedicated spectator areas.'
                                    : 'Smash Up India, Raipur\'s premier Smash Up India venue for players of all skill levels. Designed for players who value performance and comfort..',
                              ),
                              WidgetSpan(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _isDescriptionExpanded =
                                          !_isDescriptionExpanded;
                                    });
                                  },
                                  child: Text(
                                    _isDescriptionExpanded
                                        ? ' Show Less'
                                        : ' See All',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: tealColor,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 5. "AMENITIES" SECTION
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Amenities',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 16,
                          runSpacing: 12,
                          children: [
                            _buildAmenityItem(
                                context,
                                HugeIcons.strokeRoundedLocation01,
                                'Artificial Court'),
                            _buildAmenityItem(
                                context,
                                HugeIcons.strokeRoundedDroplet,
                                'Drinking Water'),
                            _buildAmenityItem(context,
                                HugeIcons.strokeRoundedCar01, 'Parking'),
                            _buildAmenityItem(context,
                                HugeIcons.strokeRoundedBath, 'Washroom'),
                            _buildAmenityItem(
                                context,
                                HugeIcons.strokeRoundedCalendar01,
                                'Corporate Events'),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 6. "ADDRESS" SECTION WITH MAP PREVIEW
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Address',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                'MSB Educational Institute Raipur, Moudhapara, Raipur, Chhattisgarh',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: context.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            _MapThumbnailWidget(onTap: _openMaps),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // 7. FOOTER POLICY & CONTACT US SECTION
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 20),
                    color: isDark
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF8FAFC),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            GestureDetector(
                              onTap: () => Get.toNamed(Routes.termsConditions),
                              child: const Text(
                                'Cancellation Policy',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: tealColor,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Get.toNamed(Routes.termsConditions),
                              child: const Text(
                                'Reschedule Policy',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: tealColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () => Get.toNamed(Routes.callSupport),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                  color: tealColor, width: 1.2),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Have a Question? Contact Us',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: tealColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: bottomInset + 20),
                ],
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildAmenityItem(
      BuildContext context, dynamic iconData, String label) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 48) / 2,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF00A88F).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: HugeIcon(
              icon: iconData,
              color: const Color(0xFF00A88F),
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookSlot3DSkeleton(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double cardWidth = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(4, (index) {
            return SizedBox(
              width: cardWidth,
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppShimmer(
                            width: cardWidth * 0.8,
                            height: 16,
                            borderRadius: 6,
                            enable3D: true,
                          ),
                          const SizedBox(height: 8),
                          AppShimmer(
                            width: cardWidth * 0.5,
                            height: 12,
                            borderRadius: 4,
                            enable3D: true,
                          ),
                        ],
                      ),
                    ),
                    AppShimmer(
                      width: double.infinity,
                      height: 38,
                      borderRadius: 10,
                      enable3D: true,
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildBookSlotGrid(
    BuildContext context,
    CreateGameController controller,
    Color tealColor,
  ) {
    return Obx(() {
      if (controller.isLoadingCourts.value) {
        return _buildBookSlot3DSkeleton(context);
      }

      final List<Map<String, dynamic>> defaultSlots = [
        {
          'name': 'Pickle Court 1',
          'price': '₹ 1200 onwards',
          'sport': 'Pickleball',
          'status': 'AVAILABLE',
        },
        {
          'name': 'Pickle Court 2',
          'price': '₹ 1200 onwards',
          'sport': 'Pickleball',
          'status': 'AVAILABLE',
        },
        {
          'name': 'Pickle Court 3',
          'price': '₹ 1200 onwards',
          'sport': 'Pickleball',
          'status': 'AVAILABLE',
        },
        {
          'name': 'Padel Court 1',
          'price': '₹ 1200 onwards',
          'sport': 'Padel',
          'status': 'AVAILABLE',
        },
      ];

      final apiCourts = controller.availableCourts;
      final List<Map<String, dynamic>> slotsToRender = [];

      if (apiCourts.isNotEmpty) {
        for (final court in apiCourts) {
          slotsToRender.add({
            'name': court.displayName,
            'price': '₹ ${court.basePricePerHour.toStringAsFixed(0)} onwards',
            'sport': court.name.contains('Padel') ? 'Padel' : 'Pickleball',
            'court': court,
            'status': court.status,
          });
        }
      } else {
        slotsToRender.addAll(defaultSlots);
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          final double totalWidth = constraints.maxWidth;
          final int crossCount =
              totalWidth > 900 ? 4 : (totalWidth > 600 ? 3 : 2);
          const double spacing = 12.0;
          final double cardWidth =
              (totalWidth - (spacing * (crossCount - 1))) / crossCount;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: slotsToRender.map((item) {
              final CourtModel? boundCourt = item['court'] as CourtModel?;
              final String name = item['name'].toString();
              final String price = item['price'].toString();
              final String sport = item['sport'].toString();
              final String status =
                  (boundCourt?.status ?? item['status'] ?? 'AVAILABLE')
                      .toString();

              return SizedBox(
                width: cardWidth,
                child: _buildSlotCard(
                  context,
                  controller,
                  name: name,
                  price: price,
                  sport: sport,
                  court: boundCourt,
                  status: status,
                  tealColor: tealColor,
                ),
              );
            }).toList(),
          );
        },
      );
    });
  }

  Widget _buildSlotCard(
    BuildContext context,
    CreateGameController controller, {
    required String name,
    required String price,
    required String sport,
    CourtModel? court,
    required String status,
    required Color tealColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final String statusUpper = status.trim().toUpperCase();
    final bool isMaintenance =
        statusUpper == 'MAINTENANCE' || statusUpper == 'UNDER_MAINTENANCE';
    final bool isBlocked = statusUpper == 'BLOCKED' ||
        statusUpper == 'CLOSED' ||
        statusUpper == 'DISABLED';
    final bool isDisabled = isMaintenance || isBlocked;

    final String buttonLabel = isMaintenance
        ? 'MAINTENANCE'
        : (isBlocked ? 'BLOCKED' : 'BOOK');

    final Color disabledBtnColor =
        isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8);

    final Color cardBgColor = isDisabled
        ? (isDark
            ? const Color(0xFF1E293B).withValues(alpha: 0.65)
            : const Color(0xFFF1F5F9))
        : (isDark ? const Color(0xFF1E293B) : Colors.white);

    final Color cardBorderColor = isDisabled
        ? (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1))
        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));

    final Color nameTextColor = isDisabled
        ? (isDark ? Colors.grey.shade400 : Colors.grey.shade600)
        : context.textPrimary;

    final Color priceTextColor = isDisabled
        ? (isDark ? Colors.grey.shade500 : Colors.grey.shade500)
        : context.textSecondary;

    return Container(
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cardBorderColor,
          width: 1.2,
        ),
        boxShadow: isDisabled
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: nameTextColor,
                          height: 1.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isDisabled) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: isMaintenance
                              ? (isDark
                                  ? const Color(0xFFD97706).withValues(alpha: 0.2)
                                  : const Color(0xFFFEF3C7))
                              : (isDark
                                  ? const Color(0xFFDC2626).withValues(alpha: 0.2)
                                  : const Color(0xFFFEE2E2)),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isMaintenance
                                ? const Color(0xFFD97706)
                                : const Color(0xFFDC2626),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          isMaintenance ? '🛠️' : '🚫',
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isDisabled
                      ? (isMaintenance ? 'Under Maintenance' : 'Court Blocked')
                      : price,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: priceTextColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          InkWell(
            onTap: isDisabled
                ? null
                : () {
                    controller.resetBookingSelection();
                    controller.selectedGameTitle.value = sport;
                    if (court != null) {
                      controller.selectCourt(court);
                    }
                    Get.toNamed(
                      Routes.createGame,
                      arguments: {
                        'sport': sport,
                        'courtId': court?.id ?? 'default_court',
                        'courtName': name,
                      },
                    );
                  },
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(10)),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: isDisabled ? disabledBtnColor : tealColor,
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(10)),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapThumbnailWidget extends StatelessWidget {
  final VoidCallback onTap;

  const _MapThumbnailWidget({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 110,
        height: 86,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 1. Realistic Vector Map Road Grid
            Positioned.fill(
              child: CustomPaint(
                painter: _MapGridPainter(isDark: isDark),
              ),
            ),

            // 2. Center Location Marker Pin with Pulse Shadow
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),

            // 3. Translucent Bottom Glassmorphic Label
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.70),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'View Map',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(
                      Icons.arrow_outward_rounded,
                      color: Colors.white,
                      size: 10,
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

class _MapGridPainter extends CustomPainter {
  final bool isDark;

  _MapGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    // Background Map Terrain Color
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Green Park Accent Block
    final parkPaint = Paint()
      ..color = isDark ? const Color(0xFF0F382C) : const Color(0xFFC6F6D5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(8, 8, 30, 24),
        const Radius.circular(6),
      ),
      parkPaint,
    );

    // Water Body Accent Block
    final waterPaint = Paint()
      ..color = isDark ? const Color(0xFF0F2B48) : const Color(0xFFBFDBFE);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - 34, size.height - 30, 28, 20),
        const Radius.circular(6),
      ),
      waterPaint,
    );

    // Road Lines
    final mainRoadPaint = Paint()
      ..color = isDark ? const Color(0xFF475569) : Colors.white
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final secondaryRoadPaint = Paint()
      ..color = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Horizontal Main Road
    canvas.drawLine(
      Offset(0, size.height * 0.45),
      Offset(size.width, size.height * 0.45),
      mainRoadPaint,
    );

    // Vertical Main Road
    canvas.drawLine(
      Offset(size.width * 0.55, 0),
      Offset(size.width * 0.55, size.height),
      mainRoadPaint,
    );

    // Diagonal Secondary Road
    canvas.drawLine(
      Offset(0, size.height * 0.8),
      Offset(size.width * 0.8, 0),
      secondaryRoadPaint,
    );

    // Secondary Branch
    canvas.drawLine(
      Offset(size.width * 0.2, 0),
      Offset(size.width * 0.2, size.height * 0.45),
      secondaryRoadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _MapGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
