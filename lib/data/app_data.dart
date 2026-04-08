import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Models
// ─────────────────────────────────────────────────────────────────────────────
class SortedCat {
  final String name;
  final IconData icon;
  const SortedCat(this.name, this.icon);
}

class SortedTask {
  final String? id;         // null before first DB write
  final String? userId;
  final String title;
  final String category;
  final String time;
  final String date;        // e.g. 'Apr 7'
  final String priority;    // 'high' | 'medium' | 'low'
  final int progress;
  bool done;

  SortedTask({
    this.id,
    this.userId,
    required this.title,
    required this.category,
    required this.time,
    required this.date,
    required this.priority,
    required this.progress,
    this.done = false,
  });

  factory SortedTask.fromJson(Map<String, dynamic> j) => SortedTask(
        id:       j['id']       as String?,
        userId:   j['user_id']  as String?,
        title:    j['title']    as String,
        category: j['category'] as String,
        time:     j['time_label'] as String? ?? '',
        date:     j['date_label'] as String? ?? '',
        priority: j['priority'] as String? ?? 'medium',
        progress: j['progress'] as int?    ?? 0,
        done:     j['done']     as bool?   ?? false,
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'title':      title,
        'category':   category,
        'time_label': time,
        'date_label': date,
        'priority':   priority,
        'progress':   progress,
        'done':       done,
      };

  SortedTask copyWith({String? id, bool? done, int? progress}) => SortedTask(
        id:       id       ?? this.id,
        userId:   userId,
        title:    title,
        category: category,
        time:     time,
        date:     date,
        priority: priority,
        progress: progress ?? this.progress,
        done:     done     ?? this.done,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Category data
// ─────────────────────────────────────────────────────────────────────────────
const cats = [
  SortedCat('Work',     Icons.laptop_mac_rounded),
  SortedCat('Personal', Icons.person_outline_rounded),
  SortedCat('Health',   Icons.favorite_border_rounded),
  SortedCat('Finance',  Icons.account_balance_wallet_outlined),
  SortedCat('Learning', Icons.auto_stories_outlined),
];

Color priorityColor(String p) {
  switch (p) {
    case 'high':   return const Color(0xFFCC4B4B);
    case 'medium': return const Color(0xFFD4C4B0);
    default:       return const Color(0xFF484848);
  }
}
