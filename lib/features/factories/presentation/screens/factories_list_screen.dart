import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/arabic_search.dart';
import '../../../../core/widgets/notifications_button.dart';
import '../providers/favorite_factories_provider.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_list.dart';
import '../../../client/presentation/widgets/client_bottom_nav_bar.dart';
import '../../../client/presentation/widgets/factory_card.dart';
import '../../../../core/theme/app_colors.dart';

class FactoriesListScreen extends ConsumerStatefulWidget {
  const FactoriesListScreen({super.key});

  @override
  ConsumerState<FactoriesListScreen> createState() =>
      _FactoriesListScreenState();
}

class _FactoriesListScreenState extends ConsumerState<FactoriesListScreen> {
  String _searchQuery = '';
  bool _onlyFavorites = false;
  String? _selectedArea;

  @override
  Widget build(BuildContext context) {
    final factoriesAsync = ref.watch(factoriesListProvider);
    final favoriteIds = ref.watch(favoriteFactoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'المصانع',
          style: TextStyle(
            color: AppColors.brand700,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: const NotificationsButton(),
        actions: [
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded,
                size: 18, color: AppColors.brand700),
            tooltip: 'الرجوع',
            onPressed: () {
              if (context.canPop()) context.pop();
            },
          ),
        ],
      ),
      // ‎-1‎: قائمة المصانع ليست إحدى وجهات التنقّل الثلاث. كانت 0 فتُضيء
      // "الرئيسية" والمستخدم ليس فيها. الشريط يبقى ليسهل الخروج، لكنه
      // لا يدّعي موقعاً.
      bottomNavigationBar: const ClientBottomNavBar(currentIndex: -1),
      body: factoriesAsync.when(
        loading: () => const LoadingList(),
        error: (error, stack) => ErrorStateView(
          message: failureMessage(error),
          onRetry: () => ref.invalidate(factoriesListProvider),
        ),
        data: (factories) {
          final areas = factories
              .map((f) => f.area?.trim())
              .where((a) => a != null && a.isNotEmpty)
              .cast<String>()
              .toSet()
              .toList()
            ..sort();

          final filteredFactories = factories.where((f) {
            if (_onlyFavorites && !favoriteIds.contains(f.factoryId)) {
              return false;
            }
            if (_selectedArea != null && f.area?.trim() != _selectedArea) {
              return false;
            }
            if (_searchQuery.isEmpty) return true;
            return arabicContains(f.factoryName, _searchQuery) ||
                arabicContains(f.area, _searchQuery) ||
                arabicContains(f.ownerName, _searchQuery);
          }).toList()
            ..sort((a, b) {
              final aFav = favoriteIds.contains(a.factoryId) ? 0 : 1;
              final bFav = favoriteIds.contains(b.factoryId) ? 0 : 1;
              final favCmp = aFav.compareTo(bFav);
              if (favCmp != 0) return favCmp;
              return a.factoryName.compareTo(b.factoryName);
            });

          return RefreshIndicator(
            onRefresh: () => ref.refresh(factoriesListProvider.future),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              children: [
                // 1. Search Bar
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: TextField(
                          onChanged: (val) =>
                              setState(() => _searchQuery = val.trim()),
                          decoration: const InputDecoration(
                            hintText: 'بحث باسم المصنع أو المنطقة...',
                            hintStyle: TextStyle(
                                fontSize: 14, color: AppColors.ink500),
                            prefixIcon: Icon(Icons.search_rounded,
                                color: AppColors.ink300, size: 22),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 1.5 Quick Filter Chips: الكل | المفضلة ★ | المناطق
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ChoiceChip(
                        label: const Text('الكل'),
                        selected: !_onlyFavorites && _selectedArea == null,
                        selectedColor: AppColors.brand800,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: (!_onlyFavorites && _selectedArea == null)
                              ? AppColors.white
                              : AppColors.ink700,
                        ),
                        onSelected: (_) => setState(() {
                          _onlyFavorites = false;
                          _selectedArea = null;
                        }),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        avatar: Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: _onlyFavorites
                              ? AppColors.white
                              : AppColors.warning,
                        ),
                        label: Text('المفضلة (${favoriteIds.length})'),
                        selected: _onlyFavorites,
                        selectedColor: AppColors.brand800,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _onlyFavorites
                              ? AppColors.white
                              : AppColors.ink700,
                        ),
                        onSelected: (sel) =>
                            setState(() => _onlyFavorites = sel),
                      ),
                      ...areas.map((area) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(area),
                              selected: _selectedArea == area,
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _selectedArea == area
                                    ? AppColors.white
                                    : AppColors.ink700,
                              ),
                              onSelected: (sel) => setState(
                                () => _selectedArea = sel ? area : null,
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Subheader & Counter
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _onlyFavorites ? 'مصانعك المفضلة' : 'المصانع المتاحة',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink900,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSunken,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${filteredFactories.length} مصنع',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.brand800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 3. Factory Cards List
                if (filteredFactories.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: EmptyState(
                      title: _onlyFavorites
                          ? 'لا توجد مصانع في المفضلة بعد'
                          : 'لا توجد نتائج مطابقة',
                      message: _onlyFavorites
                          ? 'اضغط على أيقونة النجمة ★ بجانب أي مصنع لإضافته للوصول السريع.'
                          : 'جرب البحث باسم مصنع آخر أو منطقة أخرى.',
                      icon: _onlyFavorites
                          ? Icons.star_outline_rounded
                          : Icons.factory_outlined,
                    ),
                  )
                else
                  ...filteredFactories.map((factory) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: FactoryCard(
                          factory: factory,
                          isFavorite: favoriteIds.contains(factory.factoryId),
                          onToggleFavorite: () => ref
                              .read(favoriteFactoriesProvider.notifier)
                              .toggle(factory.factoryId),
                          onQuickOrder: () => context.push(
                            '${AppRoutes.clientOrderCreate}?factoryId=${factory.factoryId}',
                          ),
                          onTap: () => context.push(
                            AppRoutes.clientFactoryDetails
                                .replaceFirst(':id', '${factory.factoryId}'),
                            extra: factory,
                          ),
                        ),
                      )),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
