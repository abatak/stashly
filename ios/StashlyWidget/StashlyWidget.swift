import SwiftUI
import WidgetKit

/// The home-screen widget: a search bar that opens Search and a button that
/// opens Quick add, through the app's stashly:// links. It shows no data,
/// so its timeline never changes.
@main
struct StashlyWidgetBundle: WidgetBundle {
  var body: some Widget {
    StashlyWidget()
  }
}

struct StashlyWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "StashlyWidget", provider: Provider()) { _ in
      StashlyWidgetView()
    }
    .configurationDisplayName("Stashly")
    .description(WidgetText.current.description)
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}

struct Entry: TimelineEntry {
  let date: Date
}

struct Provider: TimelineProvider {
  func placeholder(in context: Context) -> Entry { Entry(date: Date()) }

  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(Entry(date: Date()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    completion(Timeline(entries: [Entry(date: Date())], policy: .never))
  }
}

enum Links {
  static let search = URL(string: "stashly://open/search")!
  static let stash = URL(string: "stashly://open/stash")!
}

/// Stashly teal, darker towards the bottom.
private let brandGradient = LinearGradient(
  colors: [Color(red: 0.055, green: 0.541, blue: 0.580), Color(red: 0.027, green: 0.373, blue: 0.408)],
  startPoint: .top,
  endPoint: .bottom
)
private let brandTeal = Color(red: 0.031, green: 0.463, blue: 0.502)

struct StashlyWidgetView: View {
  @Environment(\.widgetFamily) private var family
  private let text = WidgetText.current

  var body: some View {
    content
      .widgetBackground(brandGradient)
  }

  @ViewBuilder
  private var content: some View {
    if family == .systemSmall {
      // A small widget is one tap target: search.
      VStack(alignment: .leading, spacing: 0) {
        Image("WidgetIcon").resizable().frame(width: 34, height: 34)
        Spacer(minLength: 8)
        Text(text.find)
          .font(.system(size: 20, weight: .heavy, design: .rounded))
          .foregroundColor(.white)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
        HStack(spacing: 4) {
          Image(systemName: "magnifyingglass")
          Text(text.searchShort).lineLimit(1)
        }
        .font(.caption.weight(.semibold))
        .foregroundColor(.white.opacity(0.85))
        .padding(.top, 2)
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
      .widgetURL(Links.search)
    } else {
      VStack(spacing: 12) {
        HStack(spacing: 8) {
          Image("WidgetIcon").resizable().frame(width: 28, height: 28)
          Text("Stashly")
            .font(.system(size: 17, weight: .bold, design: .rounded))
            .foregroundColor(.white)
          Spacer()
          Link(destination: Links.stash) {
            HStack(spacing: 4) {
              Image(systemName: "plus")
              Text(text.stash).lineLimit(1)
            }
            .font(.subheadline.weight(.bold))
            .foregroundColor(brandTeal)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.white))
          }
          .accessibilityLabel(text.stashDescription)
        }
        Link(destination: Links.search) {
          HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
            Text(text.searchHint).lineLimit(1)
            Spacer(minLength: 0)
          }
          .font(.subheadline)
          .foregroundColor(.white.opacity(0.9))
          .padding(.horizontal, 14)
          .frame(maxWidth: .infinity, minHeight: 44)
          .background(Capsule().fill(Color.white.opacity(0.22)))
        }
        .accessibilityLabel(text.searchDescription)
      }
    }
  }
}

private extension View {
  /// iOS 17 needs the background as a container background; earlier
  /// versions draw it behind the content.
  @ViewBuilder
  func widgetBackground(_ background: LinearGradient) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { background }
    } else {
      padding().background(background)
    }
  }
}

/// The widget's few words, in the languages the app supports.
struct WidgetText {
  let description: String
  let find: String
  let searchShort: String
  let searchHint: String
  let stash: String
  let searchDescription: String
  let stashDescription: String

  static var current: WidgetText {
    let code = Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "en"
    return all[code] ?? all["en"]!
  }

  private static let all: [String: WidgetText] = [
    "en": WidgetText(
      description: "Find your things or stash a new one.", find: "Find it in seconds",
      searchShort: "Search", searchHint: "Find keys, cables, passport…", stash: "Stash",
      searchDescription: "Search your things", stashDescription: "Stash a new item"),
    "de": WidgetText(
      description: "Finde deine Sachen oder verstaue etwas Neues.", find: "In Sekunden finden",
      searchShort: "Suchen", searchHint: "Schlüssel, Kabel, Reisepass suchen…", stash: "Verstauen",
      searchDescription: "Deine Sachen durchsuchen", stashDescription: "Neuen Gegenstand verstauen"),
    "fr": WidgetText(
      description: "Retrouvez vos affaires ou rangez-en une nouvelle.", find: "Retrouvez-le en un instant",
      searchShort: "Rechercher", searchHint: "Clés, câbles, passeport…", stash: "Ranger",
      searchDescription: "Rechercher vos affaires", stashDescription: "Ranger un nouvel objet"),
    "hr": WidgetText(
      description: "Pronađi svoje stvari ili spremi novu.", find: "Pronađi u sekundi",
      searchShort: "Traži", searchHint: "Ključevi, kabeli, putovnica…", stash: "Spremi",
      searchDescription: "Pretraži svoje stvari", stashDescription: "Spremi novi predmet"),
    "ja": WidgetText(
      description: "持ち物を探したり、新しくしまったり。", find: "すぐに見つかる",
      searchShort: "検索", searchHint: "鍵、ケーブル、パスポート…", stash: "しまう",
      searchDescription: "持ち物を検索", stashDescription: "新しいアイテムをしまう"),
    "ru": WidgetText(
      description: "Найдите вещи или уберите новую.", find: "Находите за секунды",
      searchShort: "Поиск", searchHint: "Ключи, кабели, паспорт…", stash: "Убрать",
      searchDescription: "Искать вещи", stashDescription: "Убрать новую вещь"),
    "zh": WidgetText(
      description: "查找你的物品，或收纳新物品。", find: "秒速找到",
      searchShort: "搜索", searchHint: "钥匙、数据线、护照…", stash: "收纳",
      searchDescription: "搜索你的物品", stashDescription: "收纳新物品"),
  ]
}
