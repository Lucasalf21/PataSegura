import 'package:pata_segura/features/ux-agent/domain/entities/underwriting_policy_quote.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';
import 'package:pata_segura/features/ux-agent/presentation/controller/ux_agent_controller.dart';
import 'package:pata_segura/features/profile/presentation/controller/profile_notifier.dart';

part 'plan_pricing_provider.g.dart';

const _basePrices = {
  'basic': 9.99,
  'plus': 14.99,
  'premium': 24.99,
};

// Mapeamento para o enum usado no PlanScreen
const _planMap = {
  'basic': SubscriptionPlan.basic,
  'plus': SubscriptionPlan.plus,
  'premium': SubscriptionPlan.premium,
};

class PlanPricing {
  final Map<SubscriptionPlan, double> prices;
  final double discountPercent;
  final SubscriptionPlan? recommendedPlan;
  final bool requiresUxAgent;

  const PlanPricing({
    required this.prices,
    required this.discountPercent,
    this.recommendedPlan,
    this.requiresUxAgent = false,
  });

  String formattedPrice(SubscriptionPlan plan) =>
      'EUR ${prices[plan]!.toStringAsFixed(2)}/month';

  // Preço sem desconto, para mostrar o riscado
  String formattedOriginalPrice(SubscriptionPlan plan) {
    final discountMultiplier = 1.0 - (discountPercent / 100.0);
    if (discountMultiplier == 1.0) return '';
    final original = prices[plan]! / discountMultiplier;
    return 'EUR ${original.toStringAsFixed(2)}/month';
  }
}

@riverpod
Future<PlanPricing> planPricing(Ref ref) async {
  final dashboard = await ref.watch(petDashboardProvider.future);
  final pets = dashboard.pets;

  if (pets.isEmpty) {
    // Sem pets: preços base sem desconto
    return PlanPricing(
      prices: {
        SubscriptionPlan.basic: _basePrices['basic']!,
        SubscriptionPlan.plus: _basePrices['plus']!,
        SubscriptionPlan.premium: _basePrices['premium']!,
      },
      discountPercent: 0,
    );
  }

  // Buscar o quote mais recente de cada pet em paralelo
  final histories = await Future.wait(
    pets.map((pet) => ref.watch(underwritingHistoryProvider(pet.id).future)),
  );

  // Pegar o quote mais recente que não seja erro
  final validQuotes = histories
      .map((h) => h.isNotEmpty ? h.first : null)
      .whereType<UnderwritingPolicyQuote>()
      .where((q) => q.riskBand != 'error' && q.monthlyPremium > 0)
      .toList();

  if (validQuotes.length < pets.length) {
    return PlanPricing(
      prices: {
        SubscriptionPlan.basic: _basePrices['basic']!,
        SubscriptionPlan.plus: _basePrices['plus']!,
        SubscriptionPlan.premium: _basePrices['premium']!,
      },
      discountPercent: 0,
      requiresUxAgent: true,
    );
  }

  // Usar o quote mais recente (primeiro pet) como referência para o risk factor
  // Se tiver múltiplos pets, usa a média dos risk factors
  final riskFactor = validQuotes.map((q) {
    final base = _basePrices[q.recommendedPlan.toLowerCase()] ?? _basePrices['basic']!;
    return q.monthlyPremium / base;
  }).reduce((a, b) => a + b) / validQuotes.length;

  // Desconto multi-pet: 5% por animal a partir do 2º, máx 25%
  final discountPercent = ((pets.length - 1) * 5.0).clamp(0.0, 25.0);
  final discountMultiplier = 1.0 - (discountPercent / 100.0);

  // Plano recomendado: o mais frequente entre os quotes válidos
  final recommendedPlanStr = validQuotes
      .map((q) => q.recommendedPlan.toLowerCase())
      .fold<Map<String, int>>({}, (map, plan) {
        map[plan] = (map[plan] ?? 0) + 1;
        return map;
      })
      .entries
      .reduce((a, b) => a.value >= b.value ? a : b)
      .key;

  return PlanPricing(
    prices: {
      for (final entry in _basePrices.entries)
        _planMap[entry.key]!: entry.value * riskFactor * pets.length * discountMultiplier,
    },
    discountPercent: discountPercent,
    recommendedPlan: _planMap[recommendedPlanStr],
  );
}