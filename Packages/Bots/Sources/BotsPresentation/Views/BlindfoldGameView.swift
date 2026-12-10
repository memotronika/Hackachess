//
//  BlindfoldGameView.swift
//  BotsPresentation
//

import SwiftUI
import ChessCore
import ChessUI
import BotsDomain

/// Партия с ботом вслепую: доски нет, только запись ходов.
///
/// Ход набирается записью SAN только панелью кнопок: фигуры, вертикали,
/// горизонтали и значки. Системной клавиатуры нет. Доску можно подсмотреть,
/// удерживая кнопку. Партия та же, что на доске (`BotGameViewModel`),
/// поэтому ответы бота, возврат хода и сдача работают одинаково.
struct BlindfoldGameView: View {

    let viewModel: BotGameViewModel

    @State private var input = ""
    @State private var error: BlindfoldMoveError?
    @State private var isPeeking = false
    @State private var isResignConfirming = false
    @Environment(\.dismiss) private var dismiss

    @ScaledMetric private var resultSheetHeight: CGFloat = 240

    /// Панель ввода по рядам: фигуры, вертикали, горизонтали, значки записи
    private let pieceSymbols = ["K", "Q", "R", "B", "N"]
    private let fileSymbols = ["a", "b", "c", "d", "e", "f", "g", "h"]
    private let rankSymbols = ["1", "2", "3", "4", "5", "6", "7", "8"]
    private let notationSymbols = ["x", "=", "+", "#", "O-O", "O-O-O"]

    var body: some View {
        Group {
            if case .failed(let failure) = viewModel.state {
                ContentUnavailableView(
                    L10n.gameEngineUnavailable.localized,
                    systemImage: "exclamationmark.triangle",
                    description: Text(Self.message(for: failure))
                )
            } else {
                gameLayout
            }
        }
        .navigationTitle(L10n.blindfoldTitle.localized)
        .boardScreenBackButton()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { actionsMenu }
        .task { await viewModel.start() }
        .onDisappear { viewModel.stop() }
        .sheet(item: outcomeBinding) { finished in
            BotResultView(outcome: finished.outcome, bot: viewModel.bot, showsStars: false) {
                dismiss()
            }
            .presentationDetents([.height(resultSheetHeight)])
            .interactiveDismissDisabled()
        }
        .confirmationDialog(
            L10n.resignConfirm.localized,
            isPresented: $isResignConfirming,
            titleVisibility: .visible
        ) {
            Button(L10n.actionResign.localized, role: .destructive) {
                Task { await viewModel.resign() }
            }
            Button(L10n.actionKeepPlaying.localized, role: .cancel) {}
        }
    }

    private static func message(for failure: BotGameViewModel.Failure) -> String {
        switch failure {
        case .engineDidNotStart: L10n.gameErrorEngineStart.localized
        case .engineGaveNoMove: L10n.gameErrorEngineMove.localized
        }
    }

    private var gameLayout: some View {
        VStack(spacing: 10) {
            header

            if isPeeking {
                BoardView(presenter: viewModel.presenter)
                    .allowsHitTesting(false)
                    .frame(maxHeight: .infinity, alignment: .center)
            } else {
                moveList
            }

            peekButton
            statusLine
            inputBlock
        }
        .padding(.vertical, 10)
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(spacing: 12) {
            BotAvatarView(bot: viewModel.bot, size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.name(of: viewModel.bot))
                    .font(.subheadline.weight(.medium))
                Text(L10n.botRating.localized(with: "\(viewModel.bot.elo)"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            Spacer()
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Запись партии

    /// Ходы парами: номер, ход белых, ход чёрных
    private var movePairs: [(number: Int, white: String, black: String?)] {
        stride(from: 0, to: viewModel.moveList.count, by: 2).map { index in
            let moves = viewModel.moveList
            return (index / 2 + 1, moves[index], index + 1 < moves.count ? moves[index + 1] : nil)
        }
    }

    private var moveList: some View {
        ScrollViewReader { proxy in
            List {
                if movePairs.isEmpty {
                    Text(L10n.blindfoldEmpty.localized)
                        .foregroundStyle(.secondary)
                }
                ForEach(movePairs, id: \.number) { pair in
                    HStack(spacing: 0) {
                        Text("\(pair.number).")
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .leading)
                        Text(pair.white)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(pair.black ?? "")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.body.monospaced())
                    .accessibilityElement(children: .combine)
                    .id(pair.number)
                }
            }
            .listStyle(.plain)
            .onChange(of: viewModel.moveList.count) {
                guard let last = movePairs.last?.number else { return }
                proxy.scrollTo(last, anchor: .bottom)
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: - Подсмотреть доску

    private var peekButton: some View {
        Label(L10n.blindfoldActionPeek.localized, systemImage: isPeeking ? "eye" : "eye.slash")
            .font(.subheadline)
            .padding(.vertical, 8)
            .padding(.horizontal, 14)
            .background(.quaternary, in: Capsule())
            .contentShape(Capsule())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in isPeeking = true }
                    .onEnded { _ in isPeeking = false }
            )
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { isPeeking.toggle() }
            .accessibilityIdentifier("blindfold.peek")
    }

    // MARK: - Статус и ввод

    private var statusLine: some View {
        Text(statusText)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("blindfold.status")
    }

    private var statusText: String {
        switch viewModel.state {
        case .preparing: L10n.statusPreparing.localized
        case .botThinking: L10n.statusBotThinking.localized(with: L10n.name(of: viewModel.bot))
        case .userTurn:
            if let last = viewModel.moveList.last {
                L10n.blindfoldStatusOpponentMoved.localized(with: last)
            } else {
                L10n.statusYourMove.localized
            }
        case .finished: L10n.statusFinished.localized
        case .failed: ""
        }
    }

    private var inputBlock: some View {
        VStack(spacing: 8) {
            if let error {
                Text(Self.message(for: error))
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .accessibilityIdentifier("blindfold.error")
            }

            symbolBar

            HStack(spacing: 10) {
                // Только показ набранного: ход набирается панелью, системная
                // клавиатура не нужна и закрыла бы полэкрана
                Text(input.isEmpty ? L10n.blindfoldInputPlaceholder.localized : input)
                    .font(.body.monospaced())
                    .foregroundStyle(input.isEmpty ? .secondary : .primary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(.quaternary)
                    )
                    .onChange(of: input) { error = nil }
                    .accessibilityLabel(L10n.blindfoldInputPlaceholder.localized)
                    .accessibilityValue(input)
                    .accessibilityIdentifier("blindfold.input")

                Button(action: deleteLast) {
                    Image(systemName: "delete.left")
                }
                .buttonStyle(.bordered)
                .disabled(input.isEmpty)
                .accessibilityLabel(L10n.blindfoldActionDelete.localized)
                .accessibilityIdentifier("blindfold.delete")

                Button(L10n.blindfoldActionMove.localized, action: submit)
                    .buttonStyle(.borderedProminent)
                    .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("blindfold.move")
            }
            .padding(.horizontal, 16)
        }
        .disabled(viewModel.state != .userTurn)
    }

    /// Четыре ряда: фигуры, вертикали, горизонтали, значки. Кнопка
    /// недоступна, если с ней набранное не станет ходом ни в какой позиции.
    private var symbolBar: some View {
        VStack(spacing: 6) {
            symbolRow(pieceSymbols)
            symbolRow(fileSymbols)
            symbolRow(rankSymbols)
            symbolRow(notationSymbols)
        }
        .padding(.horizontal, 16)
    }

    private func symbolRow(_ symbols: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(symbols, id: \.self) { symbol in
                Button {
                    append(symbol)
                } label: {
                    Text(symbol)
                        .font(.callout.monospaced())
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!canAppend(symbol))
                .accessibilityIdentifier("blindfold.symbol.\(symbol)")
            }
        }
    }

    private func canAppend(_ symbol: String) -> Bool {
        BlindfoldNotation.isPossiblePrefix(input + symbol)
    }

    private func append(_ symbol: String) {
        guard canAppend(symbol) else { return }
        input += symbol
    }

    private func deleteLast() {
        guard !input.isEmpty else { return }
        input.removeLast()
    }

    private func submit() {
        let error = viewModel.play(notation: input)
        if error == nil {
            input = ""
        } else if error != .empty {
            self.error = error
        }
    }

    private static func message(for error: BlindfoldMoveError) -> String {
        switch error {
        case .empty, .unrecognized: L10n.blindfoldErrorUnrecognized.localized
        case .illegal: L10n.blindfoldErrorIllegal.localized
        case .ambiguous: L10n.blindfoldErrorAmbiguous.localized
        case .promotionPieceRequired: L10n.blindfoldErrorPromotion.localized
        }
    }

    // MARK: - Действия

    private var actionsMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button {
                    Task { await viewModel.takeBack() }
                } label: {
                    Label(L10n.actionTakeBack.localized, systemImage: "arrow.uturn.backward")
                }
                Button(role: .destructive) {
                    isResignConfirming = true
                } label: {
                    Label(L10n.actionResign.localized, systemImage: "flag")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .accessibilityLabel(L10n.blindfoldActions.localized)
            }
            .disabled(viewModel.state != .userTurn)
            .accessibilityIdentifier("blindfold.actions")
        }
    }

    // MARK: - Итог

    private struct FinishedGame: Identifiable {
        let outcome: BotGameOutcome

        var id: String {
            switch outcome {
            case .userWon(let stars): "won-\(stars)"
            case .botWon: "lost"
            case .draw: "draw"
            }
        }
    }

    private var outcomeBinding: Binding<FinishedGame?> {
        Binding(
            get: {
                guard case .finished(let outcome) = viewModel.state else { return nil }
                return FinishedGame(outcome: outcome)
            },
            set: { _ in }
        )
    }
}

#if DEBUG
#Preview("Blindfold game") {
    NavigationStack {
        BlindfoldGameView(viewModel: .preview())
    }
}
#endif
