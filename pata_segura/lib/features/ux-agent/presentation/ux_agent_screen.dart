import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';
import 'package:pata_segura/features/ux-agent/presentation/controller/ux_agent_controller.dart';
import 'package:pata_segura/features/ux-agent/domain/entities/underwriting_policy_quote.dart';

class UXAgentScreen extends ConsumerStatefulWidget {
  const UXAgentScreen({super.key});

  @override
  ConsumerState<UXAgentScreen> createState() => _UXAgentScreenState();
}

class _UXAgentScreenState extends ConsumerState<UXAgentScreen> {
  bool _isRunning = false;
  List<UnderwritingPolicyQuote> _results = [];

  Future<void> _runForAll(List<dynamic> pets) async {
    setState(() {
      _isRunning = true;
      _results = [];
    });

    final notifier = ref.read(underwritingControllerProvider.notifier);

    for (final pet in pets) {
      try {
        await notifier.generatePolicyQuote(pet.id);
        // wait for the history provider and pick the latest quote
        final history = await ref.read(underwritingHistoryProvider(pet.id).future);
        if (history.isNotEmpty) {
          _results.add(history.first);
        }
      } catch (e) {
        // record a minimal error entry as a rationale only
        _results.add(UnderwritingPolicyQuote(
          id: null,
          petId: pet.id,
          subscriptionPlan: 'unknown',
          telemetryDogId: null,
          riskScore: 0,
          riskBand: 'error',
          recommendedPlan: 'basic',
          monthlyPremium: 0,
          coverageLimit: 0,
          deductible: 0,
          policySummary: 'Error running underwriting: ${e.toString()}',
          rationale: e.toString(),
          biometricsSnapshot: {},
          policyPayload: {},
        ));
      }
    }

    if (mounted) {
      setState(() {
        _isRunning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    void handleAutoRun() {
      Future.microtask(() => ref.read(autoRunUxAgentProvider.notifier).setFlag(false));
      final dashboard = ref.read(petDashboardProvider).value;
      if (dashboard != null && dashboard.pets.isNotEmpty) {
        _runForAll(dashboard.pets);
      }
    }

    ref.listen<bool>(autoRunUxAgentProvider, (previous, next) {
      if (next && !_isRunning) {
        handleAutoRun();
      }
    });

    if (ref.read(autoRunUxAgentProvider) && !_isRunning) {
      handleAutoRun();
    }

    final dashboardAsync = ref.watch(petDashboardProvider);
    final dashboard = dashboardAsync.value;
    final pets = dashboard?.pets ?? [];
    final agentState = ref.watch(underwritingControllerProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F4F1),
        foregroundColor: const Color(0xFF2C3E50),
        title: const Text('UW & Policy Agent', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        centerTitle: true,
      ),
      body: dashboardAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : pets.isEmpty
              ? _EmptyState(
                  onRetry: () => ref.refresh(petDashboardProvider.future),
                )
              : RefreshIndicator(
                  onRefresh: () async {
                    for (final pet in pets) {
                      ref.invalidate(underwritingHistoryProvider(pet.id));
                    }
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Header: show number of pets and single action to run underwriting for all
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Run underwriting for all pets (${pets.length})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF2C3E50)),
                              ),
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2E7D32),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                              onPressed: _isRunning ? null : () => _runForAll(pets),
                              icon: _isRunning ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_graph_rounded),
                              label: Text(_isRunning ? 'Running...' : 'Run for all', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Per-pet cards (hero + last result)
                      ...pets.map((pet) {
                        return Column(
                          children: [
                            _HeroCard(selectedPet: pet),
                            const SizedBox(height: 8),
                            Consumer(builder: (context, ref, _) {
                              final historyAsync = ref.watch(underwritingHistoryProvider(pet.id));
                              return historyAsync.when(
                                data: (history) {
                                  if (history.isEmpty) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 12),
                                      child: Text('No quote yet.'),
                                    );
                                  }
                                  final quote = history.first;
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _ResultCard(quote: quote),
                                  );
                                },
                                loading: () => const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(child: CircularProgressIndicator()),
                                ),
                                error: (e, _) => _ErrorCard(message: e.toString()),
                              );
                            }),
                            const SizedBox(height: 12),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.selectedPet});

  final dynamic selectedPet;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E4D2B), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E4D2B).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (selectedPet.profileImageUrl != null && selectedPet.profileImageUrl!.isNotEmpty)
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  backgroundImage: NetworkImage(selectedPet.profileImageUrl!),
                )
              else
                const Icon(Icons.pets, color: Colors.white70, size: 24),
              const SizedBox(width: 12),
              Text(
                selectedPet.name,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${selectedPet.breed} • ${selectedPet.animalType.toUpperCase()}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Age ${selectedPet.age ?? '--'}',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                ),
              )
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.petName,
    required this.isLoading,
    required this.onGenerate,
  });

  final String petName;
  final bool isLoading;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Generate personalized policy',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'The agent combines subscription tier and continuous biometrics for $petName.',
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isLoading ? null : onGenerate,
                icon: isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_graph_outlined),
                label: Text(isLoading ? 'Analyzing...' : 'Run underwriting'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.quote});

  final dynamic quote;

  @override
  Widget build(BuildContext context) {
    final riskColor = _riskColor(quote.riskBand);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: riskColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.analytics_rounded, color: riskColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Risk score ${quote.riskScore}/100',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: Color(0xFF2C3E50),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(label: quote.riskBand.toUpperCase(), color: riskColor),
                _InfoChip(label: 'Plan ${quote.recommendedPlan}', color: const Color(0xFF1976D2)),
                _InfoChip(label: 'EUR ${quote.monthlyPremium.toStringAsFixed(2)}/month', color: const Color(0xFF2E7D32)),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blueGrey.shade50),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quote.policySummary,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2C3E50),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    quote.rationale,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.quote});

  final dynamic quote;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${quote.recommendedPlan.toUpperCase()} · ${quote.riskBand}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Text('EUR ${quote.monthlyPremium.toStringAsFixed(2)}'),
              ],
            ),
            const SizedBox(height: 8),
            Text(quote.policySummary),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pets_rounded, size: 48, color: Color(0xFF2E7D32)),
            ),
            const SizedBox(height: 24),
            const Text(
              'Select a pet first',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2C3E50)),
            ),
            const SizedBox(height: 8),
            Text(
              'The underwriting agent needs an active pet context.',
              style: TextStyle(fontSize: 15, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              onPressed: onRetry,
              child: const Text('Refresh pets', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Text('No underwriting history yet.'),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: TextStyle(color: Colors.red.shade800),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

Color _riskColor(String band) {
  switch (band.toLowerCase()) {
    case 'low':
      return const Color(0xFF2E7D32);
    case 'moderate':
      return const Color(0xFF5D8C2A);
    case 'elevated':
      return const Color(0xFFB26A00);
    case 'high':
      return const Color(0xFFC62828);
    case 'critical':
      return const Color(0xFF7B1FA2);
    default:
      return const Color(0xFF546E7A);
  }
}