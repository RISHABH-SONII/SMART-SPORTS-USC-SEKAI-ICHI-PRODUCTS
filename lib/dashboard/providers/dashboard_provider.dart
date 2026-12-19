import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/dashboard_countries_response.dart';
import '../models/dashboard_events_response.dart';
import '../models/global_subscribers_response.dart';
import '../models/most_played_sports_response.dart';
import '../models/utilisation_response.dart';
import '../models/corporate_health_benefits_response.dart';
import '../models/revenue_response.dart';
import '../repositories/dashboard_repository.dart';

final selectedCountriesProvider = StateProvider<List<String>>((ref) => []);
final selectedRolesProvider = StateProvider<List<String>>((ref) => const [
  'club',
  'corporate',
  'member',
  'freelancer',
  'coach',
  'merchandizer',
  'superadmin',
  'players',
]);
final allCountriesListProvider = StateProvider<List<String>>((ref) => []);

final dashboardCountriesProvider = FutureProvider<DashboardData?>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  final countries = ref.watch(selectedCountriesProvider);
  final roles = ref.watch(selectedRolesProvider);

  try {
    final response = await repository.getCountriesReach(
      countries: countries,
      roles: roles,
    );
    return response.data;
  } catch (e) {
    throw Exception('Failed to load dashboard data: $e');
  }
});

final globalSubscribersProvider = FutureProvider<GlobalSubscribersData?>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);

  try {
    final response = await repository.getGlobalSubscribers();
    return response.data;
  } catch (e) {
    throw Exception('Failed to load global subscribers data: $e');
  }
});

final selectedEventCountriesProvider = StateProvider<List<String>>((ref) => []);
final allEventCountriesListProvider = StateProvider<List<String>>((ref) => []);

final dashboardEventsProvider = FutureProvider<DashboardEventsData?>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  final countries = ref.watch(selectedEventCountriesProvider);

  try {
    final response = await repository.getDashboardEvents(
      countries: countries,
    );
    return response.data;
  } catch (e) {
    throw Exception('Failed to load event data: $e');
  }
});

final selectedSportsYearProvider = StateProvider<int?>((ref) => null);
final selectedSportsRangeProvider = StateProvider<String>((ref) => 'All');

final mostPlayedSportsProvider = FutureProvider<MostPlayedSportsResponse>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  final year = ref.watch(selectedSportsYearProvider);
  final range = ref.watch(selectedSportsRangeProvider);

  String? apiRange;
  if (range != 'All') {
    apiRange = range.replaceAll('~', '-');
  } else {
    apiRange = 'All';
  }

  try {
    return await repository.getMostPlayedSports(
      year: year,
      range: apiRange,
    );
  } catch (e) {
    throw Exception('Failed to load most played sports data: $e');
  }
});

final utilisationCourtFilterProvider = StateProvider<String>((ref) => '7_days');
final utilisationCoachFilterProvider = StateProvider<String>((ref) => '7_days');

final utilisationProvider = FutureProvider<UtilisationResponse>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  final courtFilter = ref.watch(utilisationCourtFilterProvider);
  final coachFilter = ref.watch(utilisationCoachFilterProvider);

  try {
    return await repository.getUtilisation(
      filterByCourts: courtFilter,
      filterByCoach: coachFilter,
    );
  } catch (e) {
    throw Exception('Failed to load utilisation data: $e');
  }
});

final selectedCorporateHealthYearProvider = StateProvider<int?>((ref) => null);
final selectedCorporateHealthFilterProvider = StateProvider<List<String>>((ref) => ['All']);

final corporateHealthBenefitsProvider = FutureProvider<CorporateHealthBenefitsResponse>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  final year = ref.watch(selectedCorporateHealthYearProvider);
  final filterList = ref.watch(selectedCorporateHealthFilterProvider);

  String? apiFilter;
  if (filterList.isEmpty || filterList.contains('All')) {
    apiFilter = 'All';
  } else {
    apiFilter = filterList.map((f) => f.replaceAll('~', '-')).join(',');
  }

  try {
    return await repository.getCorporateHealthBenefits(
      year: year,
      filter: apiFilter,
    );
  } catch (e) {
    throw Exception('Failed to load corporate health benefits data: $e');
  }
});

final freelancerRevenueYearProvider = StateProvider<int?>((ref) => null);
final merchandiserRevenueYearProvider = StateProvider<int?>((ref) => null);

final revenueProvider = FutureProvider<RevenueResponse>((ref) async {
  final repository = ref.watch(dashboardRepositoryProvider);
  final freelancerYear = ref.watch(freelancerRevenueYearProvider);
  final merchandiserYear = ref.watch(merchandiserRevenueYearProvider);

  try {
    return await repository.getRevenue(
      freelancerYear: freelancerYear,
      merchandiserYear: merchandiserYear,
    );
  } catch (e) {
    throw Exception('Failed to load revenue data: $e');
  }
});
