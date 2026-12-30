> Historical implementation notes from the academic project. The final source and root README are authoritative for setup; planned architecture, sample code and targets in this document are not verified final functionality.

# UW Agent Integration Guide

## Quick Start

### 1. Setup Database

Run the SQL migration to create UW-related tables:

```bash
# Run underwriting.sql in Supabase
# Path: database/underwriting.sql

# This creates:
# - risk_assessments
# - insurance_policies  
# - uw_recommendations
```

### 2. Add to Navigation

In your app router (go_router or similar), add the UW screens:

```dart
// Example using go_router
GoRoute(
  path: '/uw/:petId',
  builder: (context, state) {
    final petId = state.pathParameters['petId']!;
    final pet = Pet(id: int.parse(petId), ...); // Fetch pet data
    return UwInitiationScreen(pet: pet);
  },
),
```

### 3. Trigger from Existing Screens

Add a button to start the UW process from pet details or home screen:

```dart
ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UwInitiationScreen(pet: pet),
      ),
    );
  },
  child: const Text('Get Insurance Quote'),
),
```

### 4. Verify Dependencies

Ensure these are in `pubspec.yaml`:

```yaml
dependencies:
  flutter_riverpod: ^3.3.1
  google_generative_ai: ^0.4.7
  flutter_gemma: ^0.14.1
  flutter_dotenv: ^6.0.1
```

### 5. Configure Environment

Ensure `.env` has:

```env
GEMINI_API_KEY=your_api_key_here
```

## File Structure

Created files follow this structure:

```
pata_segura/lib/features/ux/
├── domain/
│   ├── entities/
│   │   ├── risk_assessment.dart
│   │   ├── insurance_policy.dart
│   │   └── uw_recommendation.dart
│   └── repositories/
│       └── uw_repository.dart
├── data/
│   ├── models/
│   │   ├── risk_assessment_model.dart
│   │   ├── insurance_policy_model.dart
│   │   └── uw_recommendation_model.dart
│   └── repositories/
│       └── uw_repository_impl.dart
└── presentation/
    ├── controller/
    │   └── uw_notifier.dart
    └── screens/
        ├── uw_initiation_screen.dart
        ├── risk_analysis_screen.dart
        ├── uw_recommendation_screen.dart
        └── policy_generation_screen.dart
```

## Key Components

### 1. Entities (Domain Logic)

- `RiskAssessment` - Risk score and factors
- `InsurancePolicy` - Personalized policy details
- `UwRecommendation` - AI-generated recommendations

### 2. Repository Interface

`UwRepository` defines all operations:

- `calculateRiskAssessment()` - Main risk calculation
- `generateUwRecommendation()` - AI analysis
- `createPersonalizedPolicy()` - Policy generation
- `getLatestRiskAssessment()` - Fetch results
- `calculatePremiumAdjustment()` - Price calculation

### 3. State Management

`UwNotifier` (Riverpod) handles:

```dart
final uwNotifierProvider = StateNotifierProvider<UwNotifier, UwState>(...);

// Use in screens
ref.watch(uwNotifierProvider)              // Watch state changes
ref.read(uwNotifierProvider.notifier)      // Read notifier for actions
```

### 4. Screens (Presentation)

Four-step flow:

1. **UwInitiationScreen** - Information and start button
2. **RiskAnalysisScreen** - Display risk scores
3. **UwRecommendationScreen** - Show AI recommendations
4. **PolicyGenerationScreen** - Select plan and finalize

## Workflow

```
User Clicks "Get Insurance"
        ↓
UwInitiationScreen (Inform & Start)
        ↓
Calculate Risk (fetch telemetry, analyze)
        ↓
RiskAnalysisScreen (display results)
        ↓
Generate Recommendation (AI analysis)
        ↓
UwRecommendationScreen (show suggestions)
        ↓
User Selects Plan
        ↓
PolicyGenerationScreen (show pricing)
        ↓
Create Personalized Policy (save to DB)
        ↓
Confirmation & Success
```

## Customization Points

### 1. Adjust Risk Weights

In `uw_repository_impl.dart`, modify the weights:

```dart
final riskScore = (
  (ageBreedScore * 0.25) +      // ← Adjust these
  (activityScore * 0.20) +
  (healthScore * 0.20) +
  (claimsScore * 0.15) +
  (behavioralScore * 0.10) +
  (environmentalScore * 0.10)
);
```

### 2. Adjust Base Prices

Modify the pricing map:

```dart
static const Map<String, Map<String, double>> _basePremiums = {
  'basico': {'dog': 15.99, 'cat': 12.99},
  'plus': {'dog': 34.99, 'cat': 28.99},
  'premium': {'dog': 59.99, 'cat': 49.99},
};
```

### 3. Customize Risk Factors Detection

In `_detectHealthAlerts()`:

```dart
List<String> _detectHealthAlerts(...) {
  final alerts = <String>[];
  // Add your custom alert logic
  return alerts;
}
```

### 4. Modify AI Prompts

In `_buildUwPrompt()`:

```dart
String _buildUwPrompt(...) {
  return '''
  // Your custom prompt for Gemini API
  ''';
}
```

## Testing the Implementation

### 1. Test Risk Calculation

```dart
// In a test file
test('Calculate risk for healthy pet', () async {
  final repo = UwRepositoryImpl();
  final pet = Pet(...);  // Create test pet
  
  final assessment = await repo.calculateRiskAssessment(pet);
  
  expect(assessment.riskScore, lessThan(35));
  expect(assessment.riskCategory, 'low');
});
```

### 2. Test State Management

```dart
test('UW notifier processes steps correctly', () async {
  final notifier = UwNotifier(mockRepository);
  
  await notifier.calculateRisk(pet);
  expect(notifier.state.currentStep, 'risk_analysis');
  
  await notifier.generateRecommendation(pet);
  expect(notifier.state.recommendation, isNotNull);
});
```

### 3. Test UI Flows

Use Flutter's widget testing:

```dart
testWidgets('Risk analysis screen shows results', (tester) async {
  await tester.pumpWidget(TestApp(
    home: RiskAnalysisScreen(pet: testPet),
  ));
  
  expect(find.text('Risk Assessment'), findsOneWidget);
  expect(find.byType(LinearProgressIndicator), findsWidgets);
});
```

## Debugging

### View State Changes

```dart
// Add logging to UwNotifier
@override
void setState(VoidCallback callback) {
  print('UwState: ${state.currentStep}, loading: ${state.isLoading}');
  super.setState(callback);
}
```

### Check Database

```sql
-- Monitor risk assessments
SELECT pet_id, risk_score, risk_category, assessment_date
FROM risk_assessments
ORDER BY assessment_date DESC
LIMIT 10;

-- Check policies created
SELECT pet_id, plan_type, risk_adjusted_premium, status
FROM insurance_policies
ORDER BY created_at DESC;
```

### Monitor API Calls

```dart
// In repository implementation
Future<RiskAssessment> calculateRiskAssessment(Pet pet) async {
  print('START: calculateRiskAssessment for pet ${pet.id}');
  try {
    // ... implementation ...
    print('SUCCESS: Risk score calculated');
    return assessment;
  } catch (e) {
    print('ERROR: $e');
    rethrow;
  }
}
```

## Performance Considerations

### Optimization Tips

1. **Cache Results**
   - Risk assessments valid for 7 days
   - AI recommendations cached for 30 min

2. **Lazy Load Telemetry**
   - Fetch only recent 20 records
   - Use indexes on `pet_id` and `created_at`

3. **Batch Operations**
   - Group database queries
   - Use transactions for multi-step operations

4. **Async Loading**
   - Don't block UI during calculations
   - Show progress indicators

## Common Issues & Solutions

### Issue: Risk assessment takes too long

**Solution:**
- Check telemetry table size
- Add database indexes
- Reduce history data fetched
- Use caching

### Issue: AI analysis fails with quota exceeded

**Solution:**
- Check GEMINI_API_KEY
- Implement retry logic with exponential backoff
- Fall back to Gemma for quick analysis
- Cache results more aggressively

### Issue: Personalization notes not showing

**Solution:**
- Verify `personalizationNotes` field is populated
- Check `_generatePersonalizationNotes()` method
- Ensure policy display reads this field

## Next Steps

1. **Deploy to Supabase** - Run database migrations
2. **Set Environment Variables** - Configure API keys
3. **Test Full Flow** - Create test pet and go through UW
4. **Integrate Navigation** - Add UW screens to your app
5. **Monitor & Optimize** - Track performance and adjust weights

## Support Resources

- See `UW_AGENT_README.md` for architecture details
- Check `uw_repository_impl.dart` for implementation logic
- Review entity models for data structures
- Study Riverpod notifier for state management patterns

## Contact & Feedback

For issues or improvements:
1. Check database logs for query errors
2. Monitor API rate limits
3. Review Flutter console for exceptions
4. Verify Supabase RLS policies
