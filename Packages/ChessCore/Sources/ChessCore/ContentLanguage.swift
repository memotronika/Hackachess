//
//  ContentLanguage.swift
//  ChessCore
//
//  Язык, на котором приложение показывает тексты-данные (уроки, курсы,
//  названия фигур). Хозяин значения — приложение: оно кладёт сюда выбранный
//  пользователем язык, а пакеты читают список `preferred`. Так тексты
//  выбирают язык тем же способом, что и строки интерфейса, и не зависят
//  от подмены методов `Bundle`.
//

import Foundation

public enum ContentLanguage {

    private static let lock = NSLock()
    nonisolated(unsafe) private static var override: String?

    /// Выбранный вручную язык; nil — «Автоматически», как в системе
    public static func set(_ code: String?) {
        lock.withLock { override = code }
    }

    /// Языки по убыванию предпочтения: выбранный вручную, потом язык приложения
    /// по системе, потом системные предпочтения
    public static var preferred: [String] {
        let manual = lock.withLock { override }
        return (manual.map { [$0] } ?? []) + Bundle.main.preferredLocalizations + Locale.preferredLanguages
    }
}
