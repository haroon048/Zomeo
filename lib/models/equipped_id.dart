/// Normalises an equipped-decoration id from Firestore.
///
/// Current documents store a plain string id (`owner-frame`), but
/// legacy documents in the wild carry the same value as a map
/// (`{id: ..., type: frame}`), a one-item list, an asset path
/// (`assets/frames/owner-frame.webp`), an underscore/space variant
/// (`Owner_Frame`, `Malik Sab`) or a bare named-frame name
/// (`Malik Sab`). Casting those with `as String?` either threw
/// (killing the whole room-member stream, so the frame never
/// reached the other phone) or produced an unknown id that
/// rendered as no frame at all. Every equipped field is read
/// through here so the same frame shows on every phone.
String normalizeEquippedId(Object? value) {
  if (value == null) return '';
  if (value is List) {
    for (final entry in value) {
      final id = normalizeEquippedId(entry);
      if (id.isNotEmpty) return id;
    }
    return '';
  }
  if (value is Map) {
    // Prefer an explicit id over the descriptive fields: a map
    // like {type: frame, name: Malik Sab, id: malik-sab-frame}
    // must resolve to the id, never to the generic type word.
    for (final key in const [
      'id',
      'itemId',
      'frameId',
      'equippedFrameId',
      'equippedSeatFrameId',
      'equippedMicWaveId',
      'equippedVehicleId',
      'equippedEntryId',
      'value',
      'name',
      'type',
    ]) {
      if (!value.containsKey(key)) continue;
      final id = normalizeEquippedId(value[key]);
      // A bare category word is not an item id.
      if (id.isNotEmpty &&
          !const {
            'frame',
            'seat-frame',
            'mic-wave',
            'car',
            'entry',
          }.contains(id)) {
        return id;
      }
    }
    return '';
  }
  var text = '$value'.trim();
  if (text.isEmpty || text == 'null' || text == 'none') return '';
  // Asset path / file name -> bare id.
  text = text.split('/').last.split('\\').last;
  text = text.replaceFirst(
    RegExp(r'\.(webp|png|jpg|jpeg|gif|mp4)$', caseSensitive: false),
    '',
  );
  text = text
      .toLowerCase()
      .replaceAll(RegExp(r'[\s_]+'), '-')
      .replaceAll(RegExp(r'[^a-z0-9-]'), '')
      .replaceAll(RegExp(r'-+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');
  // Moving/poster renditions are the same frame.
  text = text.replaceFirst(RegExp(r'-(moving|poster)$'), '');
  return _aliases[text] ?? text;
}

/// Bare named-frame names (the name written on the artwork) and
/// short legacy ids -> the catalog id. Named frames always keep
/// their original name; this only maps the stored value to the
/// item whose artwork carries that name.
const Map<String, String> _aliases = {
  'cp': 'cp-matching-frame',
  'cp-matching': 'cp-matching-frame',
  'owner': 'owner-frame',
  'official': 'official-frame',
  'global-manager': 'global-manager-frame',
  'super-admin': 'super-admin-frame',
  'coin-seller': 'coin-seller-frame',
  'cs': 'cs-frame',
  'cs-leader': 'cs-leader-frame',
  'cs-host': 'cs-host-frame',
  'assistant': 'assistant-frame',
  'admin': 'admin-frame',
  'host': 'host-frame',
  'agency': 'agency-frame',
  'bd': 'bd-frame',
  'malik-sab': 'malik-sab-frame',
  'mrs-malik': 'mrs-malik-frame',
  'mrs-joker': 'mrs-joker-frame',
  'joker': 'joker-frame',
  'ice-dragon': 'ice-dragon-frame',
  'royal-crown': 'royal-crown-frame',
  'pagoda-dragon': 'pagoda-dragon-frame',
  'white-fire-dragon': 'white-fire-dragon-frame',
  'dragon-snake': 'dragon-snake-frame',
  'pagoda-girl': 'pagoda-girl-frame',
  'twin-dragon': 'twin-dragon-frame',
  'warrior-queen': 'warrior-queen-frame',
  'crimson-royal': 'crimson-royal-frame',
  'violet-royal': 'violet-royal-frame',
  'emerald-dragon': 'emerald-dragon-frame',
  'black-gold-royal': 'black-gold-royal-frame',
  'pink-pearl-royal': 'pink-pearl-royal-frame',
  'admin-dragon': 'admin-dragon-frame',
};

/// First non-empty equipped id among [keys] in [data], so a
/// legacy field name (`equippedFrame`, `frameId`) still resolves
/// when the current field is absent. An explicitly empty current
/// field is an unequip and must not resurrect a legacy value, so
/// callers pass the current key first and this only falls through
/// when that key is missing entirely.
String equippedIdFromMap(Map<String, dynamic> data, List<String> keys) {
  for (final key in keys) {
    if (!data.containsKey(key)) continue;
    return normalizeEquippedId(data[key]);
  }
  return '';
}
