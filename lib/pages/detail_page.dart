import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:resepku/models/recipe.dart';
import 'package:resepku/providers/favorite_provider.dart';
import 'package:resepku/services/recipe_service.dart';
import 'package:resepku/widgets/edit_recipe_dialog.dart';
import 'package:resepku/widgets/recipe_hero.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.recipe});

  final Recipe recipe;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

// SingleTickerProviderStateMixin: menyediakan ticker (vsync) untuk satu AnimationController
class _DetailPageState extends State<DetailPage>
    with SingleTickerProviderStateMixin {
  late int _servings;

  // Latihan 2: animasi hati "meletup" 700 ms, skala 0 -> 1,2 dengan efek pegas
  late final AnimationController _heartController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> _heartScale = Tween<double>(begin: 0, end: 1.2)
      .animate(CurvedAnimation(
    parent: _heartController,
    curve: Curves.elasticOut,
    reverseCurve: Curves.easeIn, // saat menghilang tidak memantul
  ));

  @override
  void initState() {
    super.initState();
    _servings = widget.recipe.servings;
  }

  @override
  void dispose() {
    _heartController.dispose(); // wajib: hentikan ticker saat halaman ditutup
    super.dispose();
  }

  /// Ketuk dua kali foto: tambahkan ke favorit (tidak pernah menghapus),
  /// lalu tampilkan hati putih yang meletup.
  void _onDoubleTap() {
    final favorites = context.read<FavoriteProvider>();
    if (!favorites.isFavorite(widget.recipe)) {
      favorites.toggle(widget.recipe);
    }
    _heartController.forward(from: 0).then((_) {
      if (mounted) _heartController.reverse();
    });
  }

  void _addServing() {
    setState(() {
      _servings++;
    });
  }

  void _removeServing() {
    if (_servings > 1) {
      setState(() {
        _servings--;
      });
    }
  }

  Future<void> _showEditDialog() async {
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return EditRecipeDialog(
          initialName: widget.recipe.name,
        );
      },
    );

    if (!mounted) return;
    if (newName == null || newName.isEmpty) return;

    try {
      final updated = await context.read<RecipeService>().updateRecipe(
        id: widget.recipe.id,
        name: newName,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nama resep berhasil diubah menjadi "${updated.name}".',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah resep: $e'),
        ),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Resep'),
          content: const Text('Apakah Anda yakin ingin menghapus resep ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (confirm != true) return;

    try {
      final result = await context.read<RecipeService>().deleteRecipe(
        widget.recipe.id,
      );

      if (!mounted) return;

      if (result['isDeleted'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resep berhasil dihapus.')),
        );

        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Resep gagal dihapus.')));
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menghapus resep: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final totalCalories = recipe.caloriesPerServing * _servings;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Header gambar resep
          SliverAppBar(
            pinned: true,
            expandedHeight: 260,
            actions: [
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showEditDialog();
                  } else if (value == 'delete') {
                    _confirmDelete();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Ubah nama')),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Hapus resep'),
                  ),
                ],
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                recipe.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              // Latihan 2: ketuk dua kali foto -> favorit + hati meletup
              background: GestureDetector(
                onDoubleTap: _onDoubleTap,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RecipeHero(
                      recipeId: recipe.id, // tag sama dengan di daftar dan grid
                      child: CachedNetworkImage(
                        imageUrl: recipe.image,
                        fit: BoxFit.cover,
                        placeholder: (context, url) {
                          return const Center(
                              child: CircularProgressIndicator());
                        },
                        errorWidget: (context, url, error) {
                          return const Center(
                            child: Icon(Icons.broken_image, size: 50),
                          );
                        },
                      ),
                    ),
                    // Hati putih di tengah foto; IgnorePointer agar
                    // tidak menghalangi ketukan ke GestureDetector
                    Center(
                      child: IgnorePointer(
                        child: ScaleTransition(
                          scale: _heartScale,
                          child: const Icon(
                            Icons.favorite,
                            size: 96,
                            color: Colors.white,
                            shadows: [
                              Shadow(blurRadius: 16, color: Colors.black45),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Informasi resep dan pengaturan porsi
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cuisine: ${recipe.cuisine}'),
                  Text('Kesulitan: ${recipe.difficulty}'),
                  Text('Waktu: ${recipe.totalTimeMinutes} menit'),
                  const SizedBox(height: 16),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          const Text('Jumlah Porsi'),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: _servings > 1
                                    ? _removeServing
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text(
                                '$_servings',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              IconButton(
                                onPressed: _addServing,
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                          Text('Total Kalori: $totalCalories kkal'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Judul daftar bahan
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Bahan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),

          // Daftar bahan resep
          SliverList.builder(
            itemCount: recipe.ingredients.length,
            itemBuilder: (context, index) {
              return ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: Text(recipe.ingredients[index]),
              );
            },
          ),

          // Judul "Langkah": widget biasa dibungkus SliverToBoxAdapter
          if (recipe.instructions.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Text(
                  'Langkah',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          // Daftar langkah: lazy, sama seperti daftar bahan
          SliverList.builder(
            itemCount: recipe.instructions.length,
            itemBuilder: (context, index) => ListTile(
              dense: true,
              leading: CircleAvatar(radius: 12, child: Text('${index + 1}')),
              title: Text(recipe.instructions[index]),
            ),
          ),
          // Ruang di bawah langkah terakhir
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}