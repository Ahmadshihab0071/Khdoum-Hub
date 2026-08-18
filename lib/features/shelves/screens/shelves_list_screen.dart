import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_text.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelves_provider.dart';
import '../screens/edit_shelf_screen.dart';
import '../widgets/shelf_filter_bar.dart';
import '../widgets/shelf_list_item.dart';
import '../widgets/shelf_pill_button.dart';
import '../widgets/shelf_screen_header.dart';

class ShelvesListScreen extends StatefulWidget {
  const ShelvesListScreen({super.key});

  @override
  State<ShelvesListScreen> createState() => _ShelvesListScreenState();
}

class _ShelvesListScreenState extends State<ShelvesListScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  String? get _hubId => context.read<AuthProvider>().selectedHubApiId;

  Future<void> _loadInitial() async {
    if (!mounted) return;
    final hubId = _hubId;
    if (hubId == null || hubId.isEmpty) {
      return;
    }
    await context.read<ShelvesProvider>().fetchShelves(hubId, refresh: true);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - 200) {
      return;
    }

    final hubId = _hubId;
    if (hubId == null || hubId.isEmpty) {
      return;
    }
    final provider = context.read<ShelvesProvider>();
    if (!provider.isLoading && provider.hasMore) {
      provider.fetchShelves(hubId);
    }
  }

  Future<void> _onFilterChanged(bool? value) async {
    final hubId = _hubId;
    if (hubId == null || hubId.isEmpty) {
      return;
    }
    await context.read<ShelvesProvider>().setIsActiveFilter(hubId, value);
  }

  Future<void> _onRefresh() async {
    final hubId = _hubId;
    if (hubId == null || hubId.isEmpty) {
      return;
    }
    await context.read<ShelvesProvider>().fetchShelves(hubId, refresh: true);
  }

  Future<void> _openAddShelf(List<ShelfModel> shelves) async {
    final result = await context.pushNamed<Object>(
      'add-shelf',
      extra: List<ShelfModel>.from(shelves),
    );
    if (!mounted) {
      return;
    }
    if (result == true || result is ShelfModel) {
      await _onRefresh();
    }
    if (!mounted) {
      return;
    }
    if (result is ShelfModel && result.shelfId.isNotEmpty) {
      await _openEditShelf(
        result,
        context.read<ShelvesProvider>().shelves,
      );
    }
  }

  Future<void> _openEditShelf(
    ShelfModel shelf,
    List<ShelfModel> shelves,
  ) async {
    final updated = await context.pushNamed<bool>(
      'edit-shelf',
      extra: ShelfEditArgs(
        shelf: shelf,
        existingShelves: List<ShelfModel>.from(shelves),
      ),
    );
    if (updated == true && mounted) {
      await _onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final hubId = authProvider.selectedHubApiId;
    final hubName = authProvider.selectedHubName;
    final provider = context.watch<ShelvesProvider>();
    final shelves = provider.shelves;
    final isLoading = provider.isLoading;
    final errorMessage = provider.errorMessage;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShelfScreenHeader(
                title: 'Shelves',
                hubName: hubName,
                onBack: () => context.goNamed('shipments'),
              ),
              const SizedBox(height: 30),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: ShelfFilterBar(
                      value: provider.isActiveFilter,
                      onChanged: _onFilterChanged,
                      allCount: provider.allCount,
                      activeCount: provider.activeCount,
                      inactiveCount: provider.inactiveCount,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (hubId != null && hubId.isNotEmpty)
                    ShelfPillButton(
                      title: 'Add shelf',
                      icon: Icons.person_add_alt_1,
                      onTap: () => _openAddShelf(shelves),
                    ),
                ],
              ),
              const SizedBox(height: 50),
              Expanded(
                child: _buildBody(
                  hubId,
                  shelves,
                  isLoading,
                  errorMessage,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    String? hubId,
    List<ShelfModel> shelves,
    bool isLoading,
    String? errorMessage,
  ) {
    if (hubId == null || hubId.isEmpty) {
      return const Center(
        child: CustomText(
          text: 'No hub selected.',
          fontSize: 16,
          color: kGray,
          textAlign: TextAlign.center,
        ),
      );
    }

    if (isLoading && shelves.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: kRed));
    }

    if (errorMessage != null && shelves.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomText(
              text: "Couldn't load shelves. $errorMessage",
              fontSize: 16,
              color: kGray,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ShelfPillButton(
              title: 'Retry',
              onTap: _loadInitial,
            ),
          ],
        ),
      );
    }

    if (shelves.isEmpty) {
      return const Center(
        child: CustomText(
          text: 'No shelves in this hub yet.',
          fontSize: 16,
          color: kGray,
        ),
      );
    }

    return Column(
      children: [
        const ShelfTableHeader(onExport: _noop),
        const SizedBox(height: 10),
        Expanded(
          child: RefreshIndicator(
            color: kRed,
            onRefresh: _onRefresh,
            child: ListView.separated(
              controller: _scrollController,
              itemCount: shelves.length + (isLoading ? 1 : 0),
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index >= shelves.length) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: CircularProgressIndicator(color: kRed),
                    ),
                  );
                }
                return ShelfListItem(
                  shelf: shelves[index],
                  onTap: () => _openEditShelf(shelves[index], shelves),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

void _noop() {}
