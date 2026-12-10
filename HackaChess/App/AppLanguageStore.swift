//
//  AppLanguageStore.swift
//  HackaChess
//
//  Язык приложения, меняется без перезапуска: подмена методов `Bundle`.
//

import Foundation
import Observation
import ObjectiveC
import ChessCore
import OSLog

private let languageLogger = Logger(subsystem: "HackaChess", category: "Language")

/// Выбор языка приложения
@MainActor
@Observable
final class AppLanguageStore {

    /// Языки, на которые переведено приложение (как в каталогах строк)
    nonisolated static let supported = ["en", "ru", "uk", "pt-BR", "es-419"]

    private static let storageKey = "app.language"

    /// Выбранный язык; nil — автоматически, как в системе
    private(set) var selected: String?
    /// Растёт при каждой смене: по нему пересобираются экраны
    private(set) var version = 0
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.string(forKey: Self.storageKey)
        selected = stored.flatMap { Self.supported.contains($0) ? $0 : nil }
        LanguageOverride.set(selected)
        LanguageOverride.install()
    }

    /// Язык системы, сведённый к поддерживаемым
    var systemLanguage: String {
        Bundle.preferredLocalizations(from: Self.supported, forPreferences: Locale.preferredLanguages).first ?? "en"
    }

    /// Язык, на котором приложение показано сейчас
    var effective: String { selected ?? systemLanguage }

    /// Локаль для форматов (даты, числа): у ручного выбора — его язык с регионом
    /// устройства, у автоматического — как в системе
    var locale: Locale {
        guard let selected else { return .autoupdatingCurrent }
        var components = Locale.Components(identifier: selected)
        if components.region == nil {
            components.region = Locale.current.region
        }
        return Locale(components: components)
    }

    func select(_ code: String?) {
        guard code != selected else { return }
        selected = code
        if let code {
            defaults.set(code, forKey: Self.storageKey)
        } else {
            defaults.removeObject(forKey: Self.storageKey)
        }
        LanguageOverride.set(code)
        version += 1
    }

    // MARK: - Названия

    /// Название языка `code` на языке `language`, с заглавной буквы:
    /// «Португальский (Бразилия)», «Português (Brasil)»
    static func name(of code: String, in language: String) -> String {
        let locale = Locale(identifier: language)
        guard let name = locale.localizedString(forIdentifier: code), let first = name.first else { return code }
        return String(first).uppercased(with: locale) + name.dropFirst()
    }

    /// Самоназвание: как язык пишется сам по себе
    static func nativeName(of code: String) -> String {
        name(of: code, in: code)
    }
}

/// Ручной выбор языка для подменённых методов `Bundle`. Читается с любых
/// потоков, поэтому под замком.
enum LanguageOverride {

    private static let lock = NSLock()
    nonisolated(unsafe) private static var code: String?
    nonisolated(unsafe) private static var bundles: [String: Bundle] = [:]
    nonisolated(unsafe) private static var installed = false

    static func set(_ code: String?) {
        lock.withLock {
            self.code = code
        }
        // тексты-данные (уроки, курсы) читают язык отсюда, а не из подмены Bundle
        ContentLanguage.set(code)
    }

    static var current: String? {
        lock.withLock { code }
    }

    /// Папка `<язык>.lproj` внутри бандла как отдельный бандл; nil — языка
    /// не выбрано или у бандла нет такого перевода
    static func localizedBundle(for bundle: Bundle) -> Bundle? {
        guard isAppBundle(bundle) else { return nil }
        let (code, cached): (String?, Bundle?) = lock.withLock {
            guard let code else { return (nil, nil) }
            return (code, bundles[bundle.bundlePath + "|" + code])
        }
        guard let code else { return nil }
        if let cached { return cached }

        // поиск файла — вне замка: он сам может спросить preferredLocalizations
        guard let localized = lprojBundle(in: bundle, code: code) else {
            languageLogger.error("нет перевода \(code, privacy: .public) в \(bundle.bundleURL.lastPathComponent, privacy: .public)")
            return nil
        }
        lock.withLock { bundles[bundle.bundlePath + "|" + code] = localized }
        return localized
    }

    /// Ищет `<язык>.lproj` двумя путями: по имени папки и через файл
    /// строк с явным языком (второй переживает необычные раскладки бандла)
    private static func lprojBundle(in bundle: Bundle, code: String) -> Bundle? {
        let candidates = [code, code.replacingOccurrences(of: "-", with: "_")]
        for name in candidates {
            if let path = bundle.path(forResource: name, ofType: "lproj"),
               let found = Bundle(path: path) {
                return found
            }
        }
        for table in ["Localizable", "InfoPlist"] {
            if let url = bundle.url(forResource: table, withExtension: "strings", subdirectory: nil, localization: code),
               let found = Bundle(url: url.deletingLastPathComponent()) {
                return found
            }
        }
        return nil
    }

    /// Бандл приложения или ресурсов его пакетов (лежат внутри .app).
    /// Системные бандлы подмена не трогает. Пути сравниваются без символических
    /// ссылок: `/var` и `/private/var` — одно и то же место
    static func isAppBundle(_ bundle: Bundle) -> Bool {
        let path = bundle.bundleURL.resolvingSymlinksInPath().path
        return path == appPath || path.hasPrefix(appPath + "/")
    }

    private static let appPath = Bundle.main.bundleURL.resolvingSymlinksInPath().path

    /// Подменить методы `Bundle` — один раз за запуск
    static func install() {
        let shouldInstall = lock.withLock {
            guard !installed else { return false }
            installed = true
            return true
        }
        guard shouldInstall else { return }

        exchange(
            #selector(Bundle.localizedString(forKey:value:table:)),
            #selector(Bundle.appLanguage_localizedString(forKey:value:table:))
        )
        // по строке: у Bundle есть и свойство preferredLocalizations, и классовые
        // методы с тем же именем — #selector не может выбрать
        exchange(
            NSSelectorFromString("preferredLocalizations"),
            NSSelectorFromString("appLanguage_preferredLocalizations")
        )
    }

    private static func exchange(_ original: Selector, _ replacement: Selector) {
        guard let originalMethod = class_getInstanceMethod(Bundle.self, original),
              let replacementMethod = class_getInstanceMethod(Bundle.self, replacement) else { return }
        method_exchangeImplementations(originalMethod, replacementMethod)
    }
}

extension Bundle {

    // После подмены вызов `appLanguage_…` внутри этих методов — это исходная
    // реализация `Bundle`.

    @objc func appLanguage_localizedString(forKey key: String, value: String?, table: String?) -> String {
        if let localized = LanguageOverride.localizedBundle(for: self) {
            return localized.appLanguage_localizedString(forKey: key, value: value, table: table)
        }
        return appLanguage_localizedString(forKey: key, value: value, table: table)
    }

    @objc var appLanguage_preferredLocalizations: [String] {
        if let code = LanguageOverride.current, LanguageOverride.isAppBundle(self) {
            return [code]
        }
        return self.appLanguage_preferredLocalizations
    }
}
