import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/password_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/password_categories.dart';
import '../widgets/password_card.dart';

class PasswordListScreen extends StatefulWidget {
  const PasswordListScreen({super.key});

  @override
  State<PasswordListScreen> createState() => _PasswordListScreenState();
}

class _PasswordListScreenState extends State<PasswordListScreen> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchFocused = false;
  String _selectedCategoryId = 'all';

  @override
  void initState() {
    super.initState();
    Provider.of<PasswordProvider>(context, listen: false).loadPasswords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // AppBar avec gradient bordeaux
          SliverAppBar(
            expandedHeight: 180,
            floating: false,
            pinned: true,
            backgroundColor: ThemeProvider.primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Mon Coffre-fort',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              centerTitle: true,
              background: _buildAppBarBackground(),
            ),
          ),

          // Barre de recherche
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _buildSearchBar()
                  .animate()
                  .fadeIn(duration: 400.ms)
                  .slideY(begin: 0.2, end: 0),
            ),
          ),

          // Filtres par catégorie (scrollable horizontalement)
          SliverToBoxAdapter(
            child: _buildCategoryFilters()
                .animate()
                .fadeIn(duration: 400.ms, delay: 100.ms)
                .slideX(begin: -0.1, end: 0),
          ),

          // Compteur de résultats
          Consumer<PasswordProvider>(
            builder: (context, provider, _) {
              final filtered = _getFilteredPasswords(provider);
              if (filtered.isNotEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      '${filtered.length} mot${filtered.length > 1 ? 's' : ''} de passe',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }
              return const SliverToBoxAdapter(child: SizedBox.shrink());
            },
          ),

          // Liste des mots de passe
          Consumer<PasswordProvider>(
            builder: (context, provider, _) {
              final filteredPasswords = _getFilteredPasswords(provider);

              if (filteredPasswords.isEmpty) {
                return SliverFillRemaining(
                  child: _buildEmptyState()
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .scale(begin: const Offset(0.9, 0.9)),
                );
              }

              return SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final entry = filteredPasswords[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 6.0,
                    ),
                    child: PasswordCard(entry: entry)
                        .animate()
                        .fadeIn(
                          duration: 400.ms,
                          delay: Duration(milliseconds: 50 * index),
                        )
                        .slideX(begin: 0.1, end: 0),
                  );
                }, childCount: filteredPasswords.length),
              );
            },
          ),

          // Espaceur pour le FAB
          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }

  List _getFilteredPasswords(PasswordProvider provider) {
    return provider.passwords.where((p) {
      // Filtre par catégorie
      final matchesCategory = _selectedCategoryId == 'all' ||
          (p.category ?? 'login') == _selectedCategoryId;

      // Filtre par recherche
      final matchesSearch = _searchQuery.isEmpty ||
          p.site.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.username.toLowerCase().contains(_searchQuery.toLowerCase());

      return matchesCategory && matchesSearch;
    }).toList();
  }

  Widget _buildAppBarBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ThemeProvider.primaryColor,
            ThemeProvider.primaryColor.withAlpha(200),
            const Color(0xFF5D0A15),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(20),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha(15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isSearchFocused
              ? ThemeProvider.primaryColor
              : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: _isSearchFocused
                ? ThemeProvider.primaryColor.withAlpha(30)
                : Colors.black.withAlpha(13),
            blurRadius: _isSearchFocused ? 20 : 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        onTap: () => setState(() => _isSearchFocused = true),
        onSubmitted: (_) => setState(() => _isSearchFocused = false),
        onTapOutside: (_) {
          FocusScope.of(context).unfocus();
          setState(() => _isSearchFocused = false);
        },
        decoration: InputDecoration(
          hintText: 'Rechercher...',
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 16),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: _isSearchFocused
                ? ThemeProvider.primaryColor
                : Colors.grey.shade500,
          ),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear_rounded, color: Colors.grey.shade500),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.transparent,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    // Construire les catégories qui ont des entrées + "Toutes"
    return Consumer<PasswordProvider>(
      builder: (context, provider, _) {
        // Catégories qui ont au moins un mot de passe
        final usedCategoryIds =
            provider.passwords.map((p) => p.category ?? 'login').toSet();

        final availableCategories = [
          PasswordCategories.allCategory,
          ...PasswordCategories.all
              .where((c) => usedCategoryIds.contains(c.id)),
        ];

        if (availableCategories.length <= 1 && provider.passwords.isEmpty) {
          return const SizedBox.shrink();
        }

        return SizedBox(
          height: 50,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: availableCategories.length,
            itemBuilder: (context, index) {
              final category = availableCategories[index];
              final isSelected = _selectedCategoryId == category.id;

              // Compter les items dans cette catégorie
              final count = category.id == 'all'
                  ? provider.passwords.length
                  : provider.passwords
                      .where((p) => (p.category ?? 'login') == category.id)
                      .length;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () =>
                      setState(() => _selectedCategoryId = category.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? category.color
                          : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? category.color
                            : Colors.grey.withAlpha(50),
                        width: 1.5,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: category.color.withAlpha(60),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          category.icon,
                          size: 16,
                          color: isSelected ? Colors.white : category.color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          category.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : null,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white.withAlpha(50)
                                : category.color.withAlpha(30),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color:
                                  isSelected ? Colors.white : category.color,
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildEmptyState() {
    final category = PasswordCategories.getById(
        _selectedCategoryId == 'all' ? null : _selectedCategoryId);
    final isFiltered = _selectedCategoryId != 'all' || _searchQuery.isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: (_selectedCategoryId != 'all'
                        ? category.color
                        : ThemeProvider.primaryColor)
                    .withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _searchQuery.isNotEmpty
                    ? Icons.search_off_rounded
                    : (_selectedCategoryId != 'all'
                        ? category.icon
                        : Icons.lock_open_rounded),
                size: 60,
                color: (_selectedCategoryId != 'all'
                        ? category.color
                        : ThemeProvider.primaryColor)
                    .withAlpha(150),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Aucun résultat'
                  : isFiltered
                      ? 'Aucun mot de passe dans\n"${category.label}"'
                      : 'Coffre-fort vide',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Aucun résultat pour "$_searchQuery"'
                  : isFiltered
                      ? 'Ajoutez votre premier mot de passe dans cette catégorie'
                      : 'Commencez par ajouter votre premier mot de passe',
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (isFiltered) ...[
              const SizedBox(height: 24),
              TextButton.icon(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _selectedCategoryId = 'all';
                  });
                },
                icon: const Icon(Icons.clear_all_rounded),
                label: const Text('Voir tout'),
                style: TextButton.styleFrom(
                  foregroundColor: ThemeProvider.primaryColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
