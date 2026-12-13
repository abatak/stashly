import Foundation
import SQLite3

/// Answers "where is …?" for Siri straight from the app's own database on
/// the device. Read-only; nothing leaves the phone.
enum ItemLookup {
  struct Match {
    let name: String
    let path: [String]
    let status: String
    let lentTo: String?
    /// The name is exactly what was asked for.
    var isExact = false
  }

  /// A short, speakable answer in the phone's language.
  static func answer(for spoken: String, databasePath: String? = nil) -> String {
    let text = Phrases.current
    let query = cleaned(spoken)
    guard !query.isEmpty else { return text.askAgain }
    guard let matches = find(query, databasePath: databasePath) else { return text.nothingYet }
    if matches.isEmpty {
      // "keys" also finds "Key".
      if query.count > 3, query.hasSuffix("s"),
         let singular = find(String(query.dropLast()), databasePath: databasePath),
         !singular.isEmpty {
        return describe(singular, text)
      }
      return String(format: text.notFound, spoken.trimmingCharacters(in: .whitespaces))
    }
    return describe(matches, text)
  }

  private static func describe(_ matches: [Match], _ text: Phrases) -> String {
    // An exact name wins over items that only contain the word.
    if let first = matches.first, matches.count == 1 || first.isExact {
      return sentence(first, text)
    }
    let list = matches.map { sentence($0, text) }.joined(separator: " ")
    return String(format: text.several, matches.count) + " " + list
  }

  private static func sentence(_ match: Match, _ text: Phrases) -> String {
    let place = match.path.joined(separator: ", ")
    switch match.status {
    case "lent":
      return String(format: text.lent, match.name, match.lentTo ?? "?")
    case "missing":
      return String(format: text.missing, match.name, place)
    default:
      return String(format: text.found, match.name, place)
    }
  }

  /// Lower case, punctuation as spaces, without a leading "my"/"the".
  private static func cleaned(_ spoken: String) -> String {
    var words = spoken.lowercased()
      .components(separatedBy: CharacterSet.alphanumerics.inverted)
      .joined(separator: " ")
      .split(separator: " ")
      .map(String.init)
    let fillers: Set<String> = [
      "my", "the", "a", "an", "our", "mein", "meine", "meinen", "der", "die", "das",
      "mon", "ma", "mes", "le", "la", "les", "moj", "moja", "moje", "мой", "моя", "мои",
    ]
    while let first = words.first, fillers.contains(first), words.count > 1 {
      words.removeFirst()
    }
    return words.joined(separator: " ")
  }

  /// What names are compared by: Unicode lower case ("Паспорт" and
  /// "паспорт", "Čekić" and "čekić" match), letters and digits only, so
  /// "T-shirt", "t shirt" and "tshirt" are the same.
  static func key(_ text: String) -> String {
    let scalars = text.precomposedStringWithCanonicalMapping.lowercased().unicodeScalars
    return String(String.UnicodeScalarView(scalars.filter(CharacterSet.alphanumerics.contains)))
  }

  /// Makes [key] available in SQL as stashly_key(text). SQLite's own
  /// lower() and LIKE only fold ASCII letters.
  private static func registerKeyFunction(_ db: OpaquePointer?) {
    let deterministic: Int32 = 0x800 // SQLITE_DETERMINISTIC
    sqlite3_create_function_v2(
      db, "stashly_key", 1, SQLITE_UTF8 | deterministic, nil,
      { context, _, values in
        guard let value = values?[0], let text = sqlite3_value_text(value) else {
          sqlite3_result_null(context)
          return
        }
        sqlite3_result_text(context, ItemLookup.key(String(cString: text)), -1, ItemLookup.transient)
      },
      nil, nil, nil)
  }

  /// Up to three items whose name or tag matches; nil when there is no
  /// database yet.
  static func find(_ query: String, databasePath: String? = nil) -> [Match]? {
    guard let path = databasePath ?? defaultPath,
          FileManager.default.fileExists(atPath: path) else { return nil }

    var db: OpaquePointer?
    guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
      sqlite3_close(db)
      return nil
    }
    defer { sqlite3_close(db) }
    sqlite3_busy_timeout(db, 1000)
    registerKeyFunction(db)
    let wanted = key(query)
    guard !wanted.isEmpty else { return [] }

    let sql = """
      SELECT i.name, i.location_id, i.status, i.lent_to FROM items i
      WHERE i.deleted_at IS NULL AND (
        instr(stashly_key(i.name), ?1) > 0 OR EXISTS (
          SELECT 1 FROM item_tags it JOIN tags t ON t.id = it.tag_id
          WHERE it.item_id = i.id AND instr(stashly_key(t.name), ?1) > 0))
      ORDER BY CASE WHEN stashly_key(i.name) = ?1 THEN 0
                    WHEN instr(stashly_key(i.name), ?1) = 1 THEN 1 ELSE 2 END,
               length(i.name)
      LIMIT 3
      """
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return nil }
    defer { sqlite3_finalize(statement) }
    bind(statement, 1, wanted)

    var rows: [(String, String, String, String?)] = []
    while sqlite3_step(statement) == SQLITE_ROW {
      rows.append((
        column(statement, 0) ?? "",
        column(statement, 1) ?? "",
        column(statement, 2) ?? "in_place",
        column(statement, 3)
      ))
    }
    return rows.map { name, locationId, status, lentTo in
      Match(
        name: name, path: locationPath(db, locationId), status: status, lentTo: lentTo,
        isExact: key(name) == wanted
      )
    }
  }

  /// Where sqflite keeps the app's database on iOS.
  private static var defaultPath: String? {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
      .appendingPathComponent("stashly.db").path
  }

  /// "Office, Desk, Top drawer" from the root down.
  private static func locationPath(_ db: OpaquePointer?, _ id: String) -> [String] {
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(
      db, "SELECT name, parent_id FROM locations WHERE id = ?1", -1, &statement, nil
    ) == SQLITE_OK else { return [] }
    defer { sqlite3_finalize(statement) }
    var names: [String] = []
    var current: String? = id
    // Places are nested only a few levels; the limit guards against a loop.
    while let next = current, names.count < 12 {
      sqlite3_reset(statement)
      bind(statement, 1, next)
      guard sqlite3_step(statement) == SQLITE_ROW else { break }
      names.insert(column(statement, 0) ?? "", at: 0)
      current = column(statement, 1)
    }
    return names
  }

  private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

  private static func bind(_ statement: OpaquePointer?, _ index: Int32, _ value: String) {
    sqlite3_bind_text(statement, index, value, -1, transient)
  }

  private static func column(_ statement: OpaquePointer?, _ index: Int32) -> String? {
    guard let text = sqlite3_column_text(statement, index) else { return nil }
    return String(cString: text)
  }
}

/// Siri's answers in the languages the app supports.
struct Phrases {
  let found: String
  let lent: String
  let missing: String
  let several: String
  let notFound: String
  let nothingYet: String
  let askAgain: String

  static var current: Phrases {
    let code = Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "en"
    return all[code] ?? all["en"]!
  }

  private static let all: [String: Phrases] = [
    "en": Phrases(
      found: "%@ is in %@.", lent: "%@ is lent to %@.",
      missing: "%@ is marked as missing. It was last in %@.", several: "I found %d.",
      notFound: "I couldn’t find “%@” in Stashly.", nothingYet: "Stashly has nothing stored yet.",
      askAgain: "What are you looking for?"),
    "de": Phrases(
      found: "%@ ist in %@.", lent: "%@ ist an %@ verliehen.",
      missing: "%@ ist als vermisst markiert. Zuletzt war es in %@.", several: "Ich habe %d gefunden.",
      notFound: "Ich konnte „%@“ in Stashly nicht finden.", nothingYet: "In Stashly ist noch nichts gespeichert.",
      askAgain: "Wonach suchst du?"),
    "fr": Phrases(
      found: "%@ est dans %@.", lent: "%@ est prêté à %@.",
      missing: "%@ est marqué comme perdu. Il était dans %@.", several: "J’en ai trouvé %d.",
      notFound: "Je n’ai pas trouvé « %@ » dans Stashly.", nothingYet: "Rien n’est encore rangé dans Stashly.",
      askAgain: "Que cherchez-vous ?"),
    "hr": Phrases(
      found: "%@ je u: %@.", lent: "%@ je posuđen osobi %@.",
      missing: "%@ je označen kao nestao. Zadnje je bio u: %@.", several: "Pronašao sam %d.",
      notFound: "Nisam pronašao „%@” u Stashlyju.", nothingYet: "U Stashlyju još ništa nije spremljeno.",
      askAgain: "Što tražiš?"),
    "ja": Phrases(
      found: "%@ は %@ にあります。", lent: "%@ は %@ に貸しています。",
      missing: "%@ は行方不明です。最後は %@ にありました。", several: "%d 件見つかりました。",
      notFound: "Stashly で「%@」は見つかりませんでした。", nothingYet: "Stashly にはまだ何もしまわれていません。",
      askAgain: "何を探していますか？"),
    "ru": Phrases(
      found: "%@ находится здесь: %@.", lent: "%@ одолжено: %@.",
      missing: "%@ отмечено как потерянное. В последний раз было здесь: %@.", several: "Найдено: %d.",
      notFound: "Не удалось найти «%@» в Stashly.", nothingYet: "В Stashly пока ничего нет.",
      askAgain: "Что вы ищете?"),
    "zh": Phrases(
      found: "%@ 在 %@。", lent: "%@ 借给了 %@。",
      missing: "%@ 已标记为丢失，最后在 %@。", several: "找到 %d 个。",
      notFound: "在 Stashly 中找不到“%@”。", nothingYet: "Stashly 里还没有收纳任何东西。",
      askAgain: "你在找什么？"),
  ]
}
