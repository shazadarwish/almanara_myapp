import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'book_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final favs = appState.books.where((b) => b.isFavorite).toList();
        return Scaffold(
          appBar: AppBar(title: Text(appState.tr('المفضلة', 'Favorites'))),
          body: favs.isEmpty
              ? Center(
                  child: Text(
                    appState.tr('لا توجد كتب في المفضلة', 'No favorites yet'),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: favs.length,
                  itemBuilder: (context, i) {
                    final b = favs[i];
                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        title: Text(b.title),
                        subtitle: Text(b.author),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.favorite,
                            color: AppColors.primaryOrange,
                          ),
                          onPressed: () => appState.toggleFavoriteApi(b),
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BookDetailsScreen(book: b),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
