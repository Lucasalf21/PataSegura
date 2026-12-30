import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pata_segura/features/profile/presentation/controller/profile_notifier.dart';
import 'package:pata_segura/features/profile/presentation/controller/plan_pricing_provider.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';
import 'package:pata_segura/features/ux-agent/presentation/controller/ux_agent_controller.dart';
import 'package:pata_segura/core/widgets/custom_dialog.dart';

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  static Future<void> show(BuildContext context) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.9),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return const PlanScreen();
      },
    );
  }

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  bool _dialogShown = false;

  Future<void> _showUxAgentRequiredDialog() async {
    if (_dialogShown) return;
    _dialogShown = true;

    final confirm = await showAppDialog(
      context: context,
      title: 'UX Agent Required',
      content: 'The plans pricing is based on the UX Agent. Please run the Policy Agent first to calculate your personalised pricing.',
      confirmText: 'Run Policy Agent',
    );

    if (!mounted) return;
    
    if (confirm == true) {
      Navigator.pop(context); // Close PlanScreen
      ref.read(autoRunUxAgentProvider.notifier).setFlag(true);
      ref.read(bottomNavIndexProvider.notifier).setIndex(4);
    } else {
      Navigator.pop(context); // Close PlanScreen
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPlan = ref.watch(currentPlanProvider);
    final pricingAsync = ref.watch(planPricingProvider);

    if (pricingAsync.hasValue && pricingAsync.value!.requiresUxAgent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showUxAgentRequiredDialog();
      });
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const Text(
              'Choose Your Plan',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: currentPlan.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
                error: (error, stack) => Center(
                  child: Text(
                    'Error: $error',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                data: (current) {
                  final pricing = pricingAsync.value;

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 10,
                    ),
                    children: [
                      if (pricing != null && pricing.discountPercent > 0)
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade700,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                '🐾',
                                style: TextStyle(fontSize: 16),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Multi-pet discount: ${pricing.discountPercent.toStringAsFixed(0)}% applied',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (pricingAsync.isLoading)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white54,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Calculating personalised prices…',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                      _buildPlanCard(
                        plan: SubscriptionPlan.basic,
                        color: const Color(0xFF2E7D32),
                        currentPlan: current,
                        pricing: pricing,
                        features: const [
                          'Wearable: Separate Purchase',
                          'Monitoring: 2 Sensors',
                          'TeleVet 24/7: No',
                          'Vet Copilot: No',
                          'Scan My Pet: No',
                          'Claims: Manual',
                          'Coverage: Accidents',
                          'Deductible: 20%',
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildPlanCard(
                        plan: SubscriptionPlan.plus,
                        color: const Color(0xFF2E7D32),
                        currentPlan: current,
                        pricing: pricing,
                        isPopular: true,
                        features: const [
                          'Wearable: Basic Model Included',
                          'Monitoring: 4 Sensors',
                          'TeleVet 24/7: Chat 24/7',
                          'Vet Copilot: No',
                          'Scan My Pet: No',
                          'Claims: Semi-Automatic',
                          'Coverage: Accidents + Sickness',
                          'Deductible: 10%',
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildPlanCard(
                        plan: SubscriptionPlan.premium,
                        color: const Color(0xFF1B5E20),
                        currentPlan: current,
                        pricing: pricing,
                        features: const [
                          'Wearable: Pro Model Included',
                          'Monitoring: 5 Sensors + GPS',
                          'TeleVet 24/7: Chat + Video 24/7',
                          'Vet Copilot: Full Access',
                          'Scan My Pet: Full Access',
                          'Claims: Automatic (24H)',
                          'Coverage: Accidents + Sickness + Prev.',
                          'Deductible: 0%',
                        ],
                      ),
                      const SizedBox(height: 40),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard({
    required SubscriptionPlan plan,
    required SubscriptionPlan currentPlan,
    required Color color,
    required List<String> features,
    PlanPricing? pricing,
    bool isPopular = false,
  }) {
    final isCurrentPlan = plan == currentPlan;
    final displayColor = isCurrentPlan ? Colors.grey.shade700 : color;

    final _BannerType bannerType;
    if (isCurrentPlan) {
      bannerType = _BannerType.current;
    } else if (isPopular) {
      bannerType = _BannerType.popular;
    } else {
      bannerType = _BannerType.none;
    }

    final hasBanner = bannerType != _BannerType.none;
    final bannerColor = bannerType == _BannerType.recommended
        ? Colors.amber.shade700
        : displayColor;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: hasBanner
            ? Border.all(color: bannerColor, width: 3)
            : null,
      ),
      child: Column(
        children: [
          if (hasBanner)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: bannerColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Text(
                bannerType == _BannerType.current
                    ? 'CURRENT PLAN'
                    : bannerType == _BannerType.recommended
                        ? '⭐ RECOMMENDED FOR YOUR PET'
                        : 'MOST POPULAR',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  plan.name,
                  style: TextStyle(
                    color: displayColor,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),

                ...features.map((f) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            f.contains('No') ? Icons.close : Icons.check_circle,
                            size: 16,
                            color: f.contains('No') ? Colors.red : displayColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              f,
                              style: TextStyle(
                                fontSize: 13,
                                color: f.contains('No')
                                    ? Colors.grey
                                    : Colors.black87,
                                decoration: f.contains('No')
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),

                const Divider(height: 32),

                _PriceBlock(
                  plan: plan,
                  pricing: pricing,
                  displayColor: displayColor,
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (isCurrentPlan || (pricing?.requiresUxAgent ?? false))
                        ? null
                        : () async {
                            await ref
                                .read(currentPlanProvider.notifier)
                                .setPlan(plan);
                            if (mounted) {
                              Navigator.pop(context);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: displayColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: displayColor.withOpacity(0.5),
                    ),
                    child: Text(
                      isCurrentPlan ? 'Current Plan' : 'Select Plan',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Price block ─────────────────────────────────────────────────────────────

class _PriceBlock extends StatelessWidget {
  const _PriceBlock({
    required this.plan,
    required this.pricing,
    required this.displayColor,
  });

  final SubscriptionPlan plan;
  final PlanPricing? pricing;
  final Color displayColor;

  @override
  Widget build(BuildContext context) {
    if (pricing == null || pricing!.requiresUxAgent) {
      if (pricing?.requiresUxAgent == true) {
        return const Text(
          'Run the UX Agent first',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
          textAlign: TextAlign.center,
        );
      }
      
      // Show loading indicator instead of static price fallback while loading
      return const SizedBox(
        height: 22,
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.grey,
            ),
          ),
        ),
      );
    }

    final formattedPrice = pricing!.formattedPrice(plan);
    final originalPrice = pricing!.formattedOriginalPrice(plan);
    final hasDiscount = originalPrice.isNotEmpty;

    return Column(
      children: [
        if (hasDiscount)
          Text(
            originalPrice,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade500,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        Text(
          formattedPrice,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        if (hasDiscount)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Personalised price based on your pet\'s health',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

// ─── Internal enum ────────────────────────────────────────────────────────────

enum _BannerType { none, current, recommended, popular }