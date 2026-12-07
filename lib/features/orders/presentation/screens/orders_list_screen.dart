import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/arabic_search.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/notifications_button.dart';
import '../../../../core/utils/api_enums.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_list.dart';
import '../../../../core/router/app_routes.dart';
import '../../../client/presentation/widgets/client_bottom_nav_bar.dart';
import '../providers/orders_list_controller.dart';
import '../widgets/order_card.dart';
import '../../../../core/theme/app_colors.dart';

class OrdersListScreen extends ConsumerStatefulWidget {
  const OrdersListScreen({super.key});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> {
  final _scrollController = ScrollController();
  String _searchQuery = '';
  String _selectedFilter = 'الكل';
  String? _selectedFactory;

  final List<String> _filters = [
    'الكل',
    'جديد',
    'عروض أسعار',
    'قيد المراجعة',
    'مجدول',
    'في الطريق',
    'تم التسليم'
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        ref.read(ordersListControllerProvider.notifier).loadMore();
      }
    });

    // تحديث البيانات عند فتح الشاشة — بشرط أن يكون المزوّد حيّاً من قبل.
    //
    // `OrdersListController` ينادي `loadFirstPage()` في بانيه، فاستدعاء
    // `refresh()` بلا شرط كان يُطلق طلباً شبكياً ثانياً لكل فتح للشاشة.
    // الشرط يميّز الحالتين: إن كان المزوّد قد أُنشئ الآن فحالته `Loading`
    // والطلب جارٍ، وإن كان حيّاً من قبل (شاشة الرئيسية تراقبه) فحالته
    // `Loaded` ببيانات قد تكون قديمة، فهنا فقط نُحدّث.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(ordersListControllerProvider) is OrdersListLoaded) {
        ref.read(ordersListControllerProvider.notifier).refresh();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ordersListControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'طلباتي',
          style: TextStyle(
            color: AppColors.brand700,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        leading: const NotificationsButton(),
        actions: [
          if (context.canPop())
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded,
                  size: 18, color: AppColors.brand700),
              tooltip: 'الرجوع',
              onPressed: () => context.pop(),
            ),
        ],
      ),
      bottomNavigationBar: const ClientBottomNavBar(currentIndex: 1),
      body: switch (state) {
        OrdersListInitial() || OrdersListLoading() => const LoadingList(),
        OrdersListError(message: final message) => ErrorStateView(
            message: message,
            onRetry: () =>
                ref.read(ordersListControllerProvider.notifier).loadFirstPage(),
          ),
        OrdersListLoaded(
          items: final items,
          isLoadingMore: final loadingMore,
          hasMore: final hasMore,
          loadMoreError: final loadMoreError,
        ) =>
          Column(
            children: [
              // 1. Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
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
                      hintText: 'بحث برقم الطلب أو اسم المشروع...',
                      hintStyle:
                          TextStyle(fontSize: 12, color: AppColors.ink500),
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

              // 2. Filter Chips
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = _filters[index];
                    final isSelected = _selectedFilter == filter;

                    return ChoiceChip(
                      label: Text(
                        filter,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          color:
                              isSelected ? AppColors.white : AppColors.ink500,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.brand800,
                      backgroundColor: AppColors.white,
                      side: BorderSide(
                        color:
                            isSelected ? AppColors.brand800 : AppColors.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _selectedFilter = filter);
                        }
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // 3. Filtered Orders List
              Expanded(
                child: Builder(
                  builder: (context) {
                    final factories = items
                        .map((o) => o.factoryName.trim())
                        .where((name) => name.isNotEmpty)
                        .toSet()
                        .toList()
                      ..sort();

                    final filteredItems = items.where((order) {
                      if (_selectedFactory != null &&
                          order.factoryName.trim() != _selectedFactory) {
                        return false;
                      }
                      final matchesSearch = _searchQuery.isEmpty ||
                          arabicContains(order.orderNumber, _searchQuery) ||
                          arabicContains(order.factoryName, _searchQuery) ||
                          arabicContains(order.concreteTypeName, _searchQuery);

                      if (!matchesSearch) return false;

                      if (_selectedFilter == 'الكل') return true;
                      if (_selectedFilter == 'جديد') {
                        return order.status == OrderStatus.newOrder;
                      }
                      if (_selectedFilter == 'عروض أسعار') {
                        return order.status ==
                                OrderStatus.awaitingFactoryQuote ||
                            order.status ==
                                OrderStatus.awaitingClientApproval ||
                            order.status == OrderStatus.clientRejectedQuote ||
                            order.status == OrderStatus.quoteExpired;
                      }
                      if (_selectedFilter == 'قيد المراجعة') {
                        return order.status == OrderStatus.pending ||
                            order.status == OrderStatus.approved ||
                            order.status == OrderStatus.awaitingFactoryQuote ||
                            order.status == OrderStatus.awaitingClientApproval;
                      }
                      if (_selectedFilter == 'مجدول') {
                        return order.status == OrderStatus.scheduled;
                      }
                      if (_selectedFilter == 'في الطريق') {
                        return order.status == OrderStatus.onTheWay;
                      }
                      if (_selectedFilter == 'تم التسليم') {
                        return order.status == OrderStatus.delivered ||
                            order.status == OrderStatus.closed;
                      }

                      return true;
                    }).toList();

                    if (filteredItems.isEmpty) {
                      return RefreshIndicator(
                        onRefresh: () => ref
                            .read(ordersListControllerProvider.notifier)
                            .refresh(),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 60),
                            child: Column(
                              children: [
                                EmptyState(
                                  title: 'لا توجد طلبات مطابقة',
                                  message: hasMore
                                      ? 'لم نجد طلباً مطابقاً في الطلبات المحمَّلة، وهناك صفحات لم تُحمَّل بعد.'
                                      : 'لم يتم العثور على أي طلبات في هذه الحالة.',
                                  icon: Icons.receipt_long_outlined,
                                  actionLabel: _selectedFilter != 'الكل'
                                      ? 'عرض كافة الطلبات'
                                      : 'إنشاء طلب جديد',
                                  onAction: () {
                                    if (_selectedFilter != 'الكل') {
                                      setState(() => _selectedFilter = 'الكل');
                                    } else {
                                      context.push(AppRoutes.clientOrderCreate);
                                    }
                                  },
                                ),
                                if (hasMore)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: _LoadMoreButton(
                                      isLoading: loadingMore,
                                      onPressed: () => ref
                                          .read(ordersListControllerProvider
                                              .notifier)
                                          .loadMore(),
                                      error: loadMoreError,
                                      onRetry: loadMoreError != null
                                          ? () => ref
                                              .read(ordersListControllerProvider
                                                  .notifier)
                                              .loadMore()
                                          : null,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    final totalQty = filteredItems.fold<double>(
                      0,
                      (sum, o) => sum + o.quantity,
                    );
                    final totalValue = filteredItems.fold<double>(
                      0,
                      (sum, o) => sum + (o.totalPrice ?? 0),
                    );
                    final showFooter = hasMore || loadingMore;
                    return Column(
                      children: [
                        // شريط ملخص تعاملات العميل مع المصانع (العدد، الكمية، الإجمالي + فلتر المصنع)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${filteredItems.length} طلب · ${AppFormat.cubicMetres(totalQty)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink900,
                                  ),
                                ),
                                if (totalValue > 0)
                                  Text(
                                    AppFormat.money(totalValue),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.success,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (factories.length > 1)
                          SizedBox(
                            height: 36,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              children: [
                                ChoiceChip(
                                  label: const Text('كل المصانع'),
                                  selected: _selectedFactory == null,
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: _selectedFactory == null
                                        ? AppColors.white
                                        : AppColors.ink700,
                                  ),
                                  onSelected: (_) =>
                                      setState(() => _selectedFactory = null),
                                ),
                                ...factories.map((fName) => Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(fName),
                                        selected: _selectedFactory == fName,
                                        selectedColor: AppColors.primary,
                                        labelStyle: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: _selectedFactory == fName
                                              ? AppColors.white
                                              : AppColors.ink700,
                                        ),
                                        onSelected: (sel) => setState(
                                          () => _selectedFactory =
                                              sel ? fName : null,
                                        ),
                                      ),
                                    )),
                              ],
                            ),
                          ),
                        if (factories.length > 1) const SizedBox(height: 8),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: () => ref
                                .read(ordersListControllerProvider.notifier)
                                .refresh(),
                            child: ListView.separated(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                              itemCount:
                                  filteredItems.length + (showFooter ? 1 : 0),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                if (index >= filteredItems.length) {
                                  return _LoadMoreButton(
                                    isLoading: loadingMore,
                                    onPressed: () => ref
                                        .read(ordersListControllerProvider
                                            .notifier)
                                        .loadMore(),
                                    error: loadMoreError,
                                    onRetry: loadMoreError != null
                                        ? () => ref
                                            .read(ordersListControllerProvider
                                                .notifier)
                                            .loadMore()
                                        : null,
                                  );
                                }
                                final order = filteredItems[index];
                                return OrderCard(
                                  order: order,
                                  onTap: () => context.push(
                                    AppRoutes.clientOrderDetails.replaceFirst(
                                        ':id', '${order.orderId}'),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
      },
    );
  }
}

/// تحميل الصفحة التالية بضغطة صريحة.
///
/// التمرير وحده لا يكفي: التصفية والبحث يعملان على الطلبات المحمَّلة فقط،
/// فقائمة قصيرة لا تُمرَّر ولا تُطلق `loadMore`، فتبقى بقية الصفحات بعيدة عن متناول المستخدم.
class _LoadMoreButton extends StatelessWidget {
  const _LoadMoreButton({
    required this.isLoading,
    required this.onPressed,
    this.error,
    this.onRetry,
  });

  final bool isLoading;
  final VoidCallback onPressed;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 18, color: AppColors.error),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  error!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.brand700,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text(
                  'إعادة المحاولة',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: isLoading
            ? const SizedBox(
                height: 32,
                width: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
              )
            : OutlinedButton.icon(
                onPressed: onPressed,
                icon: const Icon(Icons.expand_more_rounded, size: 20),
                label: const Text(
                  'تحميل طلبات أقدم',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.brand800,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.borderStrong),
                  backgroundColor: AppColors.white,
                  foregroundColor: AppColors.brand800,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
      ),
    );
  }
}
