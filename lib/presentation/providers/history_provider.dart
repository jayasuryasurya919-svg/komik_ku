import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/history_store.dart';
import '../../data/models/read_history.dart';

final historyStoreProvider = Provider<HistoryStore>(
  (ref) => throw UnimplementedError('HistoryStore not overridden'),
);

final historyProvider = NotifierProvider<HistoryNotifier, List<ReadHistory>>(
  HistoryNotifier.new,
);

class HistoryNotifier extends Notifier<List<ReadHistory>> {
  @override
  List<ReadHistory> build() {
    return ref.watch(historyStoreProvider).getAll();
  }

  void add(ReadHistory history) {
    ref.read(historyStoreProvider).add(history);
    state = ref.read(historyStoreProvider).getAll();
  }

  void remove(String chapterId) {
    ref.read(historyStoreProvider).remove(chapterId);
    state = ref.read(historyStoreProvider).getAll();
  }

  void clear() {
    ref.read(historyStoreProvider).clear();
    state = [];
  }
}