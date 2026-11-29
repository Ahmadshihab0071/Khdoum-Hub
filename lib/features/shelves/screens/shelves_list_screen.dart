import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/widgets/khdoum_top_bar.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/shelf_model.dart';
import '../providers/shelves_provider.dart';
import '../screens/edit_shelf_screen.dart';
import '../widgets/shelf_filter_bar.dart';
import '../widgets/shelf_list_item.dart';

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
    final hasHub = hubId != null && hubId.isNotEmpty;

    return KhdoumPage(
      controller: _scrollController,
      onRefresh: _onRefresh,
      children: [
        PageTitle(
          title: 'Hub',
          accent: 'shelves',
          subtitle: hubName.isEmpty
              ? 'Racks, rows and levels in this hub. Pick a tile to filter.'
              : 'Racks, rows and levels in $hubName. Pick a tile to filter.',
        ),
        const KhdoumTopBar(current: HubSection.shelves),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            if (hasHub)
              KButton(
                label: 'Add shelf',
                icon: (c) => BrandIcon(AppAssets.addCircle, color: c),
                onTap: () => _openAddShelf(shelves),
              ),
            KButton(
              label: 'Export',
              tone: KButtonTone.navy,
              icon: (c) => BrandIcon(AppAssets.export, color: c),
              onTap: _noop,
            ),
          ],
        ),
        ShelfFilterBar(
          value: provider.isActiveFilter,
          onChanged: _onFilterChanged,
          allCount: provider.allCount,
          activeCount: provider.activeCount,
          inactiveCount: provider.inactiveCount,
        ),
        _buildBody(hubId, shelves, isLoading, errorMessage),
      ],
    );
  }

  Widget _buildBody(
    String? hubId,
    List<ShelfModel> shelves,
    bool isLoading,
    String? errorMessage,
  ) {
    Widget message(String text, {Widget? action}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
          child: Column(
            children: [
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppTextStyles.body(fontSize: 18, color: kMuted),
              ),
              if (action != null) ...[const SizedBox(height: 16), action],
            ],
          ),
        );

    Widget rows;
    if (hubId == null || hubId.isEmpty) {
      rows = message('No hub selected.');
    } else if (isLoading && shelves.isEmpty) {
      rows = const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: kSacredOrange)),
      );
    } else if (errorMessage != null && shelves.isEmpty) {
      rows = message(
        "Couldn't load shelves. $errorMessage",
        action: KButton(label: 'Retry', small: true, onTap: _loadInitial),
      );
    } else if (shelves.isEmpty) {
      rows = message('No shelves in this hub yet.');
    } else {
      rows = Column(
        children: [
          for (var i = 0; i < shelves.length; i++)
            ShelfListItem(
              shelf: shelves[i],
              isLast: i == shelves.length - 1 && !isLoading,
              onTap: () => _openEditShelf(shelves[i], shelves),
            ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(color: kSacredOrange),
              ),
            ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final tableWidth = constraints.maxWidth < kShelfTableMinWidth
            ? kShelfTableMinWidth
            : constraints.maxWidth;
        final table = SizedBox(
          width: tableWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [const ShelfTableHeader(), rows],
          ),
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: ColoredBox(
            color: kRowFill,
            child: tableWidth > constraints.maxWidth
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: table,
                  )
                : table,
          ),
        );
      },
    );
  }
}

void _noop() {}
