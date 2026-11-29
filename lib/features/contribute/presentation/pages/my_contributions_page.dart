import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:read_buddy_app/core/di/injection.dart';
import 'package:read_buddy_app/core/network/api_constants.dart';
import 'package:read_buddy_app/core/theme/app_colors.dart';
import 'package:read_buddy_app/core/utils/error_handler.dart';
import 'package:read_buddy_app/features/contribute/data/money_donation_service.dart';
import 'package:read_buddy_app/features/contribute/presentation/bloc/contribute_cubit.dart';
import 'package:read_buddy_app/features/contribute/presentation/widgets/contribution_utils.dart';
import 'package:read_buddy_app/features/donate/domain/entities/donation_stats.dart';
import 'package:read_buddy_app/features/donate/presentation/bloc/donate_book_bloc.dart';
import 'package:read_buddy_app/features/donate/presentation/widgets/donation_book_card.dart';
import 'package:read_buddy_app/features/donate/presentation/widgets/donation_status.dart';
import 'package:url_launcher/url_launcher.dart';

class MyContributionsPage extends StatelessWidget {
  const MyContributionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => getIt<DonateBookBloc>()..add(LoadDonationStats()),
        ),
        BlocProvider(
          create: (_) => ContributeCubit(MoneyDonationService(getIt<Dio>()))
            ..loadMoneyDonations(),
        ),
      ],
      child: const _MyContributionsContent(),
    );
  }
}

class _MyContributionsContent extends StatefulWidget {
  const _MyContributionsContent();

  @override
  State<_MyContributionsContent> createState() =>
      _MyContributionsContentState();
}

class _MyContributionsContentState extends State<_MyContributionsContent>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My Contributions',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimaryColor(context),
          ),
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondaryColor(context),
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Books'),
            Tab(text: 'Money'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _BooksTab(),
          _MoneyTab(),
        ],
      ),
    );
  }
}

// ─── Books Tab ────────────────────────────────────────────────

class _BooksTab extends StatelessWidget {
  const _BooksTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DonateBookBloc, DonateBookState>(
      builder: (context, state) {
        if (state is DonateBookLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is DonateBookError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text(state.message),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () =>
                      context.read<DonateBookBloc>().add(LoadDonationStats()),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (state is DonationStatsLoaded) {
          final books = allBooksSorted(state.stats.bookStatusList);

          if (books.isEmpty) {
            return _buildEmpty(
              context,
              'No donations yet.\n'
              'Books appear here after you donate and once admin processes them.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: books.length,
            itemBuilder: (context, index) {
              final book = books[index];
              return DonationBookCard(
                book: book,
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => _DonationDetailsSheet(book: book),
                ),
              );
            },
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _DonationDetailsSheet extends StatefulWidget {
  const _DonationDetailsSheet({required this.book});

  final BookStatusItem book;

  @override
  State<_DonationDetailsSheet> createState() => _DonationDetailsSheetState();
}

class _DonationDetailsSheetState extends State<_DonationDetailsSheet> {
  late Future<Map<String, dynamic>> _detailsFuture;

  @override
  void initState() {
    super.initState();
    _detailsFuture = _loadDetails();
  }

  Future<Map<String, dynamic>> _loadDetails() async {
    final response =
        await getIt<Dio>().get(ApiConstants.donationById(widget.book.id));
    final data = response.data;
    if (data is! Map) {
      throw const FormatException('Unexpected donation details response');
    }
    final donation = data['donation'];
    if (donation is! Map) {
      throw const FormatException('Donation details were not returned');
    }
    return Map<String, dynamic>.from(donation);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<Map<String, dynamic>>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load donation details.'),
                  TextButton(
                    onPressed: () =>
                        setState(() => _detailsFuture = _loadDetails()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final donation = snapshot.data!;
          final status = resolveDonationStatus(
            donation['status']?.toString() ?? widget.book.status,
          );
          final pickup = _asMap(donation['pickupDetails']) ??
              widget.book.pickupDetails;
          final dropoff =
              _asMap(donation['dropDetails']) ?? widget.book.dropDetails;
          final createdAt = DateTime.tryParse(
            donation['createdAt']?.toString() ?? widget.book.createdAt ?? '',
          );
          final coverImageUrl = donation['coverImageUrl']?.toString() ??
              widget.book.coverImageUrl;
          final receiptUrl = donation['receiptUrl']?.toString();
          final categoryName = _value(_asMap(donation['category']) ?? {}, 'name') ??
              widget.book.categoryName;
          final libraryValue = dropoff?['libraryId'];
          final libraryData = _asMap(libraryValue);
          final libraryName =
              _value(libraryData ?? {}, 'name') ?? libraryValue?.toString();

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (coverImageUrl?.isNotEmpty == true)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      coverImageUrl!,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  donation['title']?.toString() ?? widget.book.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                _optionalDetail(donation, 'author', 'Author'),
                const SizedBox(height: 8),
                _detailRow('Status', status.label, valueColor: status.color),
                _detailRow(
                  'Format',
                  _readable(
                    donation['format']?.toString() ?? widget.book.format,
                  ),
                ),
                _optionalDetail(
                  donation,
                  'condition',
                  'Condition',
                  formatter: _readable,
                ),
                if (categoryName?.isNotEmpty == true)
                  _detailRow('Category', categoryName!),
                _optionalDetail(donation, 'language', 'Language'),
                _optionalDetail(donation, 'description', 'Description'),
                if (createdAt != null)
                  _detailRow(
                    'Submitted',
                    '${createdAt.day}/${createdAt.month}/${createdAt.year}',
                  ),
                _detailRow(
                  'Fulfillment',
                  donation['fulfillmentType'] == 'PICKUP'
                      ? 'Pickup'
                      : donation['fulfillmentType'] == 'DROP_OFF'
                          ? 'Drop-off'
                          : _readable(
                              donation['fulfillmentType']?.toString() ??
                                  'Unknown',
                            ),
                ),
                if (pickup != null) ...[
                  const Divider(height: 24),
                  Text(
                    'Pickup details',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  _optionalDetail(pickup, 'name', 'Contact'),
                  _optionalDetail(pickup, 'phoneNumber', 'Phone'),
                  _optionalDetail(pickup, 'address', 'Address'),
                  _optionalDetail(pickup, 'pincode', 'PIN code'),
                  _optionalDetail(
                    pickup,
                    'preferredDate',
                    'Preferred date',
                    formatter: _formatDate,
                  ),
                ],
                if (dropoff != null) ...[
                  const Divider(height: 24),
                  Text(
                    'Drop-off details',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (libraryName?.isNotEmpty == true)
                    _detailRow(
                      libraryData == null ? 'Library ID' : 'Library',
                      libraryName!,
                    ),
                  _optionalDetail(
                    dropoff,
                    'preferredDate',
                    'Preferred date',
                    formatter: _formatDate,
                  ),
                ],
                if (receiptUrl != null && receiptUrl.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _openReceipt(context, receiptUrl),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('View drop-off receipt'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openReceipt(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt link is unavailable.')),
      );
      return;
    }
    try {
      final opened =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the receipt.')),
        );
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorHandler.getErrorMessage(error))),
      );
    }
  }

  static Map<String, dynamic>? _asMap(dynamic value) {
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  static Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String? _value(Map<String, dynamic> details, String key) {
    final value = details[key]?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }

  static Widget _optionalDetail(
    Map<String, dynamic> details,
    String key,
    String label, {
    String Function(String)? formatter,
  }) {
    final value = _value(details, key);
    if (value == null) return const SizedBox.shrink();
    return _detailRow(label, formatter?.call(value) ?? value);
  }

  static String _readable(String value) =>
      value.replaceAll('_', ' ').trim().toLowerCase();

  static String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day}/${date.month}/${date.year}';
  }
}

// ─── Money Tab ────────────────────────────────────────────────

class _MoneyTab extends StatelessWidget {
  const _MoneyTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ContributeCubit, ContributeState>(
      builder: (context, state) {
        if (state is ContributeLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is ContributeError) {
          return _buildEmpty(context, 'Could not load money donations.');
        }
        if (state is ContributeLoaded) {
          if (state.moneyDonations.isEmpty) {
            return _buildEmpty(context, 'No money donations yet.');
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.moneyDonations.length,
            itemBuilder: (context, index) {
              final donation = state.moneyDonations[index];
              final dt = DateTime.tryParse(donation.createdAt);
              final dateStr = dt != null
                  ? '${dt.day} ${monthName(dt.month)} ${dt.year}'
                  : '';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceColor(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderColor(context)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.attach_money,
                        color: Color(0xFFF59E0B),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '\u20B9${donation.amount}',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: AppColors.textPrimaryColor(context),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            dateStr,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: AppColors.textSecondaryColor(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    buildStatusBadge(donation.status),
                  ],
                ),
              );
            },
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────

Widget _buildEmpty(BuildContext context, String message) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 48,
            color: AppColors.textMutedColor(context),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.textSecondaryColor(context),
            ),
          ),
        ],
      ),
    ),
  );
}
