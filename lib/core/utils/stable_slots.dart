/// Reconciles a fresh [ranking] with the order already on screen so items
/// keep their places.
///
/// Every item of [previous] that is still in [ranking] stays in its slot.
/// A slot whose item left the ranking is taken by the best-ranked newcomer;
/// newcomers left over go at the end, and slots with no newcomer to fill
/// them close up. The result holds exactly the items of [ranking].
List<T> stableSlots<T>(List<T> previous, List<T> ranking) {
  final ranked = ranking.toSet();
  final kept = previous.toSet();
  final newcomers = [
    for (final item in ranking)
      if (!kept.contains(item)) item,
  ].iterator;
  final slots = [
    for (final item in previous)
      if (ranked.contains(item))
        item
      else if (newcomers.moveNext())
        newcomers.current,
  ];
  while (newcomers.moveNext()) {
    slots.add(newcomers.current);
  }
  return slots;
}
