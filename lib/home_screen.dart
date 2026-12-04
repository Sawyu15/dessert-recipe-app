import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class Recipe {
  final int id;
  final String name;
  final String category;
  final int minutes;
  final String difficulty;
  final IconData icon;
  final List<String> ingredients;
  final List<String> instructions;

  const Recipe({
    required this.id,
    required this.name,
    required this.category,
    required this.minutes,
    required this.difficulty,
    required this.icon,
    required this.ingredients,
    required this.instructions,
  });
}

const List<String> categories = [
  'All',
  'Cakes & Brownies',
  'Cookies & Pastries',
  'Puddings & Custards',
  'Asian Desserts',
];

List<Recipe> createRecipes() {
  final List<Recipe> result = [];
  int id = 1;

  void addCategory(
    String category,
    List<String> names,
    IconData icon,
    List<String> ingredients,
    List<String> instructions,
    int minutes,
    String difficulty,
  ) {
    for (final name in names) {
      result.add(
        Recipe(
          id: id++,
          name: name,
          category: category,
          minutes: minutes,
          difficulty: difficulty,
          icon: icon,
          ingredients: ingredients,
          instructions: instructions,
        ),
      );
    }
  }

  addCategory(
    'Cakes & Brownies',
    [
      'Chocolate Cake',
      'Red Velvet Cake',
      'Vanilla Sponge Cake',
      'Chocolate Brownies',
      'Carrot Cake',
      'Cheesecake',
      'Lemon Cake',
      'Strawberry Cake',
      'Banana Cake',
      'Marble Cake',
    ],
    Icons.cake,
    [
      '2 cups flour',
      '1 cup sugar',
      '2 eggs',
      '1/2 cup milk',
      '1/2 cup butter',
      '1 tsp baking powder',
    ],
    [
      'Preheat the oven to 180°C.',
      'Mix the dry ingredients in a bowl.',
      'Add eggs, milk and melted butter. Mix well.',
      'Pour into a prepared baking pan.',
      'Bake until cooked through. Let cool before serving.',
    ],
    45,
    'Medium',
  );

  addCategory(
    'Cookies & Pastries',
    [
      'Chocolate Chip Cookies',
      'Butter Cookies',
      'Sugar Cookies',
      'Oatmeal Cookies',
      'Peanut Butter Cookies',
      'Chocolate Croissants',
      'Apple Turnovers',
      'Cinnamon Rolls',
      'Strawberry Tarts',
      'Macarons',
    ],
    Icons.bakery_dining,
    [
      '2 cups flour',
      '1/2 cup butter',
      '1/2 cup sugar',
      '1 egg',
      '1 tsp vanilla extract',
    ],
    [
      'Preheat the oven to 180°C.',
      'Mix the butter and sugar until smooth.',
      'Add the egg and vanilla, then mix in the flour.',
      'Shape the mixture or prepare your pastry.',
      'Bake until golden. Allow to cool before serving.',
    ],
    30,
    'Easy',
  );

  addCategory(
    'Puddings & Custards',
    [
      'Vanilla Pudding',
      'Chocolate Pudding',
      'Caramel Custard',
      'Crème Brûlée',
      'Mango Pudding',
      'Bread Pudding',
      'Rice Pudding',
      'Coconut Custard',
      'Coffee Pudding',
      'Strawberry Panna Cotta',
    ],
    Icons.icecream,
    [
      '2 cups milk',
      '1/4 cup sugar',
      '2 eggs',
      '1 tsp vanilla extract',
    ],
    [
      'Combine the milk and sugar in a saucepan.',
      'Whisk the eggs in a separate bowl.',
      'Gradually combine the mixtures while stirring.',
      'Cook gently until thickened, or bake in a water bath if required.',
      'Cool and refrigerate until set.',
    ],
    25,
    'Easy',
  );

  addCategory(
    'Asian Desserts',
    [
      'Mango Sticky Rice',
      'Thai Coconut Pancakes',
      'Matcha Cake',
      'Japanese Mochi',
      'Dorayaki',
      'Thai Banana in Coconut Milk',
      'Black Sesame Balls',
      'Hong Kong Egg Tarts',
      'Coconut Jelly',
      'Taiwanese Taro Balls',
    ],
    Icons.rice_bowl,
    [
      '1 cup glutinous rice',
      '1 cup coconut milk',
      '2 tbsp sugar',
      'A pinch of salt',
      'Fruit or toppings as desired',
    ],
    [
      'Prepare and cook the main ingredients.',
      'Warm the coconut milk with sugar and salt.',
      'Combine the ingredients according to the dessert style.',
      'Prepare the appropriate filling or toppings.',
      'Serve warm or chilled as appropriate.',
    ],
    35,
    'Medium',
  );

  return result;
}

final List<Recipe> allRecipes = createRecipes();

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController searchController =
      TextEditingController();

  String selectedCategory = 'All';
  String searchText = '';
  bool showFavoritesOnly = false;

  final Set<int> favoriteIds = {};

@override
void initState() {
  super.initState();
  loadFavorites();
}

Future<void> loadFavorites() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final userId = prefs.getInt('user_id');

    if (token == null || userId == null) return;

    final response = await http.get(
      Uri.parse('http://10.0.2.2:3000/api/favorites/$userId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      debugPrint('Load favorites failed: ${response.body}');
      return;
    }

    final data = jsonDecode(response.body);
    final List items = data is List
        ? data
        : (data['favorites'] ?? data['data'] ?? []);

    if (!mounted) return;

    setState(() {
      favoriteIds
        ..clear()
        ..addAll(items.map((item) {
          final id = item is Map
              ? item['recipe_id'] ?? item['recipeId'] ?? item['id']
              : item;
          return int.parse(id.toString());
        }));
    });
  } catch (e) {
    debugPrint('Error loading favorites: $e');
  }
}

  
 @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<Recipe> get filteredRecipes {
    return allRecipes.where((recipe) {
      final matchesCategory = selectedCategory == 'All' ||
          recipe.category == selectedCategory;

      final matchesSearch = recipe.name
          .toLowerCase()
          .contains(searchText.toLowerCase());

      final matchesFavorite =
          !showFavoritesOnly || favoriteIds.contains(recipe.id);

      return matchesCategory && matchesSearch && matchesFavorite;
    }).toList();
  }

  Future<void> toggleFavorite(int recipeId) async {
  final wasFavorite = favoriteIds.contains(recipeId);

  setState(() {
    if (wasFavorite) {
      favoriteIds.remove(recipeId);
    } else {
      favoriteIds.add(recipeId);
    }
  });

  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final userId = prefs.getInt('user_id');

    if (token == null || userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please log in with Remember Me enabled.'),
          ),
        );
      }
      return;
    }

    final url = wasFavorite
        ? 'http://10.0.2.2:3000/api/favorites/$userId/$recipeId'
        : 'http://10.0.2.2:3000/api/favorites';

    final response = wasFavorite
        ? await http.delete(
            Uri.parse(url),
            headers: {'Authorization': 'Bearer $token'},
          )
        : await http.post(
            Uri.parse(url),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'user_id': userId,
              'recipe_id': recipeId,
            }),
          );

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception('Server returned ${response.statusCode}');
    }
  } catch (e) {
    if (!mounted) return;

    // Restore the previous favorite state if saving fails.
    setState(() {
      if (wasFavorite) {
        favoriteIds.add(recipeId);
      } else {
        favoriteIds.remove(recipeId);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not save favorite: $e')),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    final recipes = filteredRecipes;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sweet Moments 🍰',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFFFE5EC),
        actions: [
          IconButton(
            tooltip: showFavoritesOnly
                ? 'Show all recipes'
                : 'Show favorites',
            icon: Icon(
              showFavoritesOnly
                  ? Icons.favorite
                  : Icons.favorite_border,
              color: Colors.pink,
            ),
            onPressed: () {
              setState(() {
                showFavoritesOnly = !showFavoritesOnly;
              });
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search dessert recipes...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchText.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          setState(() => searchText = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() => searchText = value);
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Dessert Categories',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),

          SizedBox(
  height: 50,
  child: ListView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    children: categories.map((category) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(category),
          selected: selectedCategory == category,
          selectedColor: const Color(0xFFFFC5D4),
          onSelected: (_) {
            setState(() {
              selectedCategory = category;
            });
          },
        ),
      );
    }).toList(),
  ),
),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: Text(
              showFavoritesOnly
                  ? 'My Favorite Recipes (${recipes.length})'
                  : 'Recipes (${recipes.length})',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: recipes.isEmpty
                ? const Center(
                    child: Text(
                      'No recipes found. Try another search.',
                    ),
                  )
                : ListView.builder(
                    itemCount: recipes.length,
                    itemBuilder: (context, index) {
                      final recipe = recipes[index];
                      final isFavorite =
                          favoriteIds.contains(recipe.id);

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        color: Colors.white,
                        child: ListTile(
                          contentPadding:
                              const EdgeInsets.all(10),
                          leading: Container(
                            width: 65,
                            height: 65,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE5EC),
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: Icon(
                              recipe.icon,
                              size: 34,
                              color: const Color(0xFFD66B88),
                            ),
                          ),
                          title: Text(
                            recipe.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Padding(
                            padding:
                                const EdgeInsets.only(top: 6),
                            child: Text(
                              '${recipe.category}\n'
                              '${recipe.minutes} min • '
                              '${recipe.difficulty}',
                            ),
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: isFavorite
                                ? 'Remove favorite'
                                : 'Add favorite',
                            icon: Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: isFavorite
                                  ? Colors.pink
                                  : Colors.grey,
                            ),
                            onPressed: () {
                              toggleFavorite(recipe.id);
                            },
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RecipeDetailScreen(
                                  recipe: recipe,
                                  isFavorite: isFavorite,
                                  onToggleFavorite: () {
                                    toggleFavorite(recipe.id);
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class RecipeDetailScreen extends StatefulWidget {
  final Recipe recipe;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  State<RecipeDetailScreen> createState() =>
      _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late bool favorite;

  @override
  void initState() {
    super.initState();
    favorite = widget.isFavorite;
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe Details'),
        backgroundColor: const Color(0xFFFFE5EC),
        actions: [
          IconButton(
            tooltip: favorite ? 'Remove favorite' : 'Add favorite',
            icon: Icon(
              favorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.pink,
            ),
            onPressed: () {
              widget.onToggleFavorite();
              setState(() => favorite = !favorite);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 170,
            decoration: BoxDecoration(
              color: const Color(0xFFFFE5EC),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              recipe.icon,
              size: 100,
              color: const Color(0xFFD66B88),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            recipe.name,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(recipe.category),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.access_time, color: Colors.pink),
              const SizedBox(width: 6),
              Text('${recipe.minutes} minutes'),
              const SizedBox(width: 20),
              const Icon(
                Icons.signal_cellular_alt,
                color: Colors.pink,
              ),
              const SizedBox(width: 6),
              Text(recipe.difficulty),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Ingredients',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...recipe.ingredients.map(
            (ingredient) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: Colors.pink,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(ingredient)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Instructions',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ...recipe.instructions.asMap().entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: const Color(0xFFFFE5EC),
                    child: Text('${entry.key + 1}'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(entry.value)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
 