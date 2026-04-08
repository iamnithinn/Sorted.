import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/app_data.dart';

class TaskService {
  TaskService._();
  static final TaskService instance = TaskService._();

  SupabaseClient get _c => Supabase.instance.client;
  String get _uid => _c.auth.currentUser!.id;

  // ── Fetch ──────────────────────────────────────────────────────────────────

  Future<List<SortedTask>> fetchTasks() async {
    final data = await _c
        .from('tasks')
        .select()
        .eq('user_id', _uid)
        .order('created_at', ascending: false);
    return (data as List<dynamic>)
        .map((e) => SortedTask.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ── Create ─────────────────────────────────────────────────────────────────

  /// Inserts a new task and returns the saved copy (which has an `id`).
  Future<SortedTask> createTask(SortedTask task) async {
    final payload = task.toJson()..['user_id'] = _uid;
    final data = await _c
        .from('tasks')
        .insert(payload)
        .select()
        .single();
    return SortedTask.fromJson(data);
  }

  // ── Update ─────────────────────────────────────────────────────────────────

  Future<void> toggleDone(String id, bool done) async {
    await _c.from('tasks').update({'done': done}).eq('id', id);
  }

  Future<void> updateProgress(String id, int progress) async {
    await _c.from('tasks').update({'progress': progress}).eq('id', id);
  }

  Future<void> updateTask(SortedTask task) async {
    assert(task.id != null, 'Cannot update a task without an id');
    await _c.from('tasks').update(task.toJson()).eq('id', task.id!);
  }

  // ── Delete ─────────────────────────────────────────────────────────────────

  Future<void> deleteTask(String id) async {
    await _c.from('tasks').delete().eq('id', id);
  }
}
