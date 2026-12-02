import SwiftUI
import AVFAudio

struct WordCardsView: View {
    @State private var viewModel: WordCardsViewModel
    @State private var isFlipped = false
    // Кеш id слів, позначених "вже знаю" — щоб можна було позначати прямо
    // тут, під час першого проходження категорії карточками, а не тільки
    // пізніше в "Словнику". Такі слова GetWordsUseCase прибирає з усіх вправ
    // цієї категорії (переклад, рівні, речення).
    @State private var knownWordIds: Set<String> = KnownWordsStore.knownIds()
    @Environment(\.dismiss) private var dismiss
    /// Якщо задано — на останній картці кнопка "вперед" стає кнопкою
    /// "До вправ", яка веде прямо в практику категорії. Звичайний
    /// NavigationLink-перехід (а не dismiss() + прапорець у батьківському
    /// екрані) — той варіант не спрацьовував, бо закриття поточного екрана
    /// й відкриття нового одночасно конфліктували в NavigationStack.
    private let practiceDestination: (() -> AnyView)?

    init(categoryId: String, getWordsUseCase: GetWordsUseCase, audioPlayer: AudioPlayer, startWordId: String? = nil, practiceDestination: (() -> AnyView)? = nil) {
        _viewModel = State(wrappedValue: WordCardsViewModel(
            categoryId: categoryId,
            getWordsUseCase: getWordsUseCase,
            audioPlayer: audioPlayer,
            startWordId: startWordId
        ))
        self.practiceDestination = practiceDestination
    }

    private var isLastWord: Bool {
        !viewModel.words.isEmpty && viewModel.currentIndex == viewModel.words.count - 1
    }

    private var progress: Double {
        guard !viewModel.words.isEmpty else { return 0 }
        return Double(viewModel.currentIndex + 1) / Double(viewModel.words.count)
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar

            Group {
                if viewModel.isLoading {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = viewModel.errorMessage {
                    Text(error).font(.appBodyRegular).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let word = viewModel.currentWord {
                    VStack(spacing: 20) {
                        ZStack {
                            if isFlipped {
                                cardBack(word: word)
                                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                            } else {
                                cardFront(word: word)
                            }
                        }
                        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.4)) {
                                isFlipped.toggle()
                            }
                        }
                        // Свайп по картці — вліво: наступне слово, вправо:
                        // попереднє. Працює поряд зі стрілками знизу (кому як
                        // зручніше) і не заважає тапу для перегортання картки,
                        // бо DragGesture спрацьовує лише після реального зсуву
                        // пальця (minimumDistance), а не одразу на дотик.
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 24)
                                .onEnded { value in
                                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                                    if value.translation.width < -40 {
                                        goToNext()
                                    } else if value.translation.width > 40 {
                                        goToPrevious()
                                    }
                                }
                        )

                        Text(isFlipped ? " " : "Торкнись, щоб побачити слово")
                            .font(.appBodySmall)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .overlay(alignment: .topTrailing) {
                        knownToggleButton(for: word)
                            .padding(.top, 16)
                            .padding(.trailing, 28)
                    }
                } else {
                    Text("Немає слів").font(.appBodyRegular).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }

            bottomBar
        }
        .appScreenBackground()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await viewModel.loadWords()
        }
    }

    // MARK: - Верхня панель: закрити, прогрес, лічильник

    private var topBar: some View {
        HStack(spacing: 14) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 34, height: 34)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemGray5))
                    Capsule().fill(Color.appAccent).frame(width: max(6, geo.size.width * progress))
                }
            }
            .frame(height: 6)

            Text("\(viewModel.words.isEmpty ? 0 : viewModel.currentIndex + 1) / \(viewModel.words.count)")
                .font(.appCaption)
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .padding(.horizontal, 16)
        .padding(.top, 52)
        .padding(.bottom, 12)
    }

    /// Зірочка "я вже знаю це слово" прямо на картці — тап одразу перемикає
    /// позначку (KnownWordsStore), не чекаючи, поки людина дійде до Словника.
    private func knownToggleButton(for word: Word) -> some View {
        let isKnown = knownWordIds.contains(word.id)
        return Button {
            KnownWordsStore.setKnown(!isKnown, for: word.id)
            if isKnown {
                knownWordIds.remove(word.id)
            } else {
                knownWordIds.insert(word.id)
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: isKnown ? "star.fill" : "star")
                Text("Знаю")
            }
            .font(AppFont.interMedium(13))
            .foregroundStyle(isKnown ? .white : Color.appAccent)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                if isKnown {
                    Capsule().fill(Color.appCorrect)
                } else {
                    Capsule().fill(.ultraThinMaterial)
                }
            }
        }
    }

    // MARK: - Нижня панель: попереднє / наступне слово

    private var bottomBar: some View {
        HStack {
            Button {
                goToPrevious()
            } label: {
                Image(systemName: "arrow.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(viewModel.currentIndex == 0 ? Color(.tertiaryLabel) : .primary)
                    .frame(width: 48, height: 48)
                    .overlay(Circle().stroke(Color(.systemGray4), lineWidth: 1.5))
            }
            .disabled(viewModel.currentIndex == 0)

            Spacer()

            if isLastWord, let practiceDestination {
                NavigationLink {
                    practiceDestination()
                } label: {
                    HStack(spacing: 6) {
                        Text("До вправ")
                        Image(systemName: "arrow.right")
                    }
                    .font(AppFont.interMedium(15))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .background(Color.appAccent, in: Capsule())
                }
            } else {
                Button {
                    goToNext()
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.appAccent, in: Circle())
                }
                .disabled(viewModel.words.isEmpty || isLastWord)
                .opacity(viewModel.words.isEmpty || isLastWord ? 0.4 : 1)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 4)
        .padding(.bottom, 20)
    }

    private func goToNext() {
        isFlipped = false
        viewModel.next()
    }

    private func goToPrevious() {
        isFlipped = false
        viewModel.previous()
    }

    @ViewBuilder
    private func cardFront(word: Word) -> some View {
        Image(word.imageAsset)
            .resizable()
            .scaledToFit()
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private func cardBack(word: Word) -> some View {
        VStack(spacing: 14) {
            Text(word.term)
                .font(AppFont.playfairBold(34))
                .multilineTextAlignment(.center)
            if let phonetic = word.phonetic {
                Text(phonetic)
                    .font(.appBodyRegular)
                    .foregroundStyle(.secondary)
            }
            Button {
                viewModel.playCurrentWordAudio()
            } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(Color.appAccent)
                    .frame(width: 44, height: 44)
                    .background(Color.appAccent.opacity(0.12), in: Circle())
            }
            Text(word.translation)
                .font(.appHeadline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(.secondary)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
