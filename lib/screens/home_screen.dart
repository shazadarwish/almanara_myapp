import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'add_book_screen.dart';
import 'book_details_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'الكل';
  String _searchQuery = '';
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshCatalog(showLoader: false);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refreshCatalog({bool showLoader = true}) async {
    if (showLoader && mounted) {
      setState(() => _isRefreshing = true);
    }
    try {
      await Future.wait([
        appState.fetchBooksApi(
          search: _searchQuery,
          category: _selectedCategory,
        ),
        if (appState.hasToken) appState.fetchNotificationsApi(),
      ]);
    } finally {
      if (mounted && showLoader) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  String _coverAssetForBookId(String id) {
    switch (id) {
      case 'ab1':
        return 'assets/images/ab1.jpg';
      case 'ab2':
        return 'assets/images/ab2.jpg';
      case 'ab3':
        return 'assets/images/ab3.jpg';
      case 'ab4':
        return 'assets/images/ab4.jpg';
      default:
        return 'assets/images/$id.jpg';
    }
  }

  Widget _buildBookCover(String bookId) {
    final assetPath = _coverAssetForBookId(bookId);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Image.asset(
        assetPath,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.lightOrange,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: const Center(
            child: Icon(
              Icons.book_rounded,
              size: 54,
              color: AppColors.primaryOrange,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final filteredBooks = appState.books.where((book) {
          final matchesCategory =
              _selectedCategory == 'الكل' || book.category == _selectedCategory;
          final q = _searchQuery.trim().toLowerCase();
          final matchesSearch =
              q.isEmpty ||
              book.title.toLowerCase().contains(q) ||
              book.author.toLowerCase().contains(q) ||
              book.category.toLowerCase().contains(q);
          return matchesCategory && matchesSearch;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(appState.tr('المنارة', 'Al-Manara')),
            actions: [
              Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      );
                      if (mounted && appState.hasToken) {
                        appState.fetchNotificationsApi();
                      }
                    },
                  ),
                  if (appState.notifications.isNotEmpty)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          floatingActionButton: appState.isLibrarian
              ? FloatingActionButton.extended(
                  backgroundColor: AppColors.primaryOrange,
                  foregroundColor: Colors.white,
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddBookScreen()),
                    );
                    if (mounted) {
                      _refreshCatalog(showLoader: false);
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: Text(appState.tr('إضافة كتاب', 'Add Book')),
                )
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  onSubmitted: (_) => _refreshCatalog(showLoader: false),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: appState.tr(
                      'ابحث عن كتاب، مؤلف، أو تصنيف...',
                      'Search...',
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.primaryOrange,
                    ),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                              _refreshCatalog(showLoader: false);
                            },
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 46,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: appState.categories.length,
                  itemBuilder: (context, index) {
                    final cat = appState.categories[index];
                    final isSelected = cat == _selectedCategory;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        selectedColor: AppColors.primaryOrange,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textDark,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: (_) {
                          setState(() => _selectedCategory = cat);
                          _refreshCatalog(showLoader: false);
                        },
                      ),
                    );
                  },
                ),
              ),
              if (_isRefreshing)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: LinearProgressIndicator(
                    color: AppColors.primaryOrange,
                    minHeight: 2,
                  ),
                ),
              const SizedBox(height: 6),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primaryOrange,
                  onRefresh: () => _refreshCatalog(showLoader: true),
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: filteredBooks.length,
                    itemBuilder: (context, index) {
                      final book = filteredBooks[index];
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BookDetailsScreen(book: book),
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Stack(
                                  children: [
                                    _buildBookCover(book.id),
                                    Positioned(
                                      top: 6,
                                      left: 6,
                                      child: CircleAvatar(
                                        radius: 16,
                                        backgroundColor: Colors.white,
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          icon: Icon(
                                            book.isFavorite
                                                ? Icons.favorite
                                                : Icons.favorite_border,
                                            size: 18,
                                            color: AppColors.primaryOrange,
                                          ),
                                          onPressed: () =>
                                              appState.toggleFavorite(book.id),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      book.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      book.author,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textGrey,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${book.price.toInt()} ل.س',
                                          style: const TextStyle(
                                            color: AppColors.darkOrange,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          appState.tr(
                                            'متوفر: ${book.quantity}',
                                            'Qty: ${book.quantity}',
                                          ),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: book.quantity > 0
                                                ? AppColors.successGreen
                                                : Colors.red,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
