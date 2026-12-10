//
//  LicensesView.swift
//  HackaChess
//

import SwiftUI

/// Сторонний компонент, использованный в приложении.
/// `file` — текст лицензии в `Resources/Licenses` (nil — без текста, только ссылка).
struct ThirdPartyNotice: Identifiable, Hashable {
    let name: String
    let usage: AppL10n
    let license: String
    let file: String?
    let url: URL?

    var id: String { name }

    /// Код: условия MIT, Apache 2.0, BSD и zlib требуют приложить текст лицензии
    static let components: [ThirdPartyNotice] = [
        ThirdPartyNotice(
            name: "Arasan",
            usage: .licensesUsageEngine,
            license: "MIT License · © 1994-2026 Jon Dart",
            file: "license-arasan",
            url: URL(string: "https://www.arasanchess.org")
        ),
    ]
}

/// «Настройки» → «Лицензии»: компоненты с их лицензиями.
struct LicensesView: View {

    var body: some View {
        List {
            Section {
                ForEach(ThirdPartyNotice.components) { notice in
                    NavigationLink {
                        LicenseTextView(notice: notice)
                    } label: {
                        noticeLabel(notice)
                    }
                }
            } footer: {
                Text(AppL10n.licensesFooter.localized)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .navigationTitle(AppL10n.licensesTitle.localized)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func noticeLabel(_ notice: ThirdPartyNotice) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(notice.name)
            Text(notice.usage.localized)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(notice.license)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Полный текст лицензии из бандла.
struct LicenseTextView: View {
    let notice: ThirdPartyNotice

    private var text: String {
        guard let file = notice.file,
              let url = Bundle.main.url(forResource: file, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return notice.license }
        return Self.reflow(text)
    }

    /// Файлы лицензий свёрстаны под 80 колонок: строки абзаца склеиваются,
    /// чтобы текст переносился по ширине экрана; линии из дефисов убираются.
    static func reflow(_ text: String) -> String {
        text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { line in line.isEmpty || !line.allSatisfy { $0 == "-" || $0 == "=" } }
            .split(separator: "", omittingEmptySubsequences: true)
            .map { $0.joined(separator: " ") }
            .joined(separator: "\n\n")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let url = notice.url {
                    Link(url.absoluteString, destination: url)
                        .font(.footnote)
                }
                Text(text)
                    .font(.footnote)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle(notice.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Licenses") {
    NavigationStack {
        LicensesView()
    }
}
