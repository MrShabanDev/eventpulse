import '../models/category.dart';
import 'base_repository.dart';

/// Category reads (admin writes live in [AdminRepository]).
class CategoryRepository extends BaseRepository {
  Future<List<Category>> listActive() async {
    final rows = await client
        .from('categories')
        .select()
        .eq('is_active', true)
        .order('name', ascending: true);
    return rows.map(Category.fromJson).toList();
  }
}
