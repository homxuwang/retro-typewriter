import SwiftUI

/// Full vintage letter reading stage with deterministic ink preview,
/// leading into the Envelope & Wax Seal ritual or direct export.
struct LetterPreviewView: View {
    @Environment(\.dismiss) private var dismiss

    let document: Document
    let environment: AppEnvironment
    let router: AppRouter

    @State private var showingEnvelopeFlow = false
    @State private var showingExportSheet = false
    @State private var showingDeleteConfirm = false
    @State private var showingOpenEarlyConfirm = false
    @State private var isFavorite: Bool = false
    @State private var refreshToken: Int = 0
    @State private var measuredPaperWidth: CGFloat = 340

    private let catalog = ThemeCatalog.shared

    var body: some View {
        let paper = catalog.paper(id: document.paperID)
        let ink = catalog.ink(id: document.inkID)
        let font = catalog.fontScheme(id: document.fontID)
        let meta = document.letterMetadata
        let isSealed = (meta?.sealedAt != nil)
        let capsuleState = FutureLetterState.evaluate(unlockAt: meta?.unlockAt)

        VStack(spacing: 0) {
            ScrollView {
                GeometryReader { proxy in
                    Color.clear.preference(key: LetterWidthPrefKey.self, value: proxy.size.width)
                }
                .frame(height: 0)

                if case let .sealedUntil(unlockDate) = capsuleState, let meta {
                    timeCapsuleCurtain(meta: meta, unlockDate: unlockDate)
                } else {
                    VStack(spacing: DesignTokens.Spacing.lg) {
                        // If sealed, display the finished envelope emblem card above the letter sheet
                        if isSealed, let meta {
                            let envelope = catalog.envelope(id: meta.envelopeID)
                            let seal = catalog.waxSeal(id: meta.waxSealID)
                            let stamp = meta.stampID.map { catalog.stamp(id: $0) }
                            VintageEnvelopeView(
                                envelope: envelope,
                                waxSeal: seal,
                                stamp: stamp,
                                recipient: meta.recipient,
                                isSealed: true
                            )
                            .frame(maxWidth: 320)
                            .padding(.top, DesignTokens.Spacing.xs)
                        }

                        // Full deterministic-ink letter paper sheet
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                            HStack {
                                if let meta, !meta.recipient.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    Text(meta.recipient)
                                        .font(DesignTokens.Typography.editorialSubhead)
                                        .foregroundStyle(Color(hex: ink.hexColor))
                                }
                                Spacer()
                                Text(formattedDate)
                                    .font(DesignTokens.Typography.monoCaption)
                                    .tracking(1.0)
                                    .foregroundStyle(Color(hex: ink.hexColor).opacity(0.60))
                            }

                            if !document.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Text(document.title)
                                    .font(DesignTokens.Typography.editorialTitle)
                                    .foregroundStyle(Color(hex: ink.hexColor))
                            }

                            Rectangle()
                                .fill(Color(hex: paper.ruleColorHex).opacity(0.75))
                                .frame(height: 0.8)

                            DeterministicInkBodyView(
                                text: document.bodyText.isEmpty ? String(localized: "editor.placeholder") : document.bodyText,
                                renderSeed: document.unsignedRenderSeed,
                                inkTheme: ink,
                                fontScheme: font,
                                width: max(220, measuredPaperWidth - 52)
                            )
                            .id(refreshToken)

                            if let meta, (!meta.signature.isEmpty || !meta.sender.isEmpty) {
                                HStack {
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 4) {
                                        if !meta.signature.isEmpty {
                                            Text(meta.signature)
                                                .font(.custom("CourierPrime-Italic", size: 15))
                                                .foregroundStyle(Color(hex: ink.hexColor).opacity(0.85))
                                        }
                                        if !meta.sender.isEmpty {
                                            Text(meta.sender)
                                                .font(DesignTokens.Typography.editorialSubhead)
                                                .foregroundStyle(Color(hex: ink.hexColor))
                                        }
                                    }
                                }
                                .padding(.top, DesignTokens.Spacing.md)
                            }
                        }
                        .padding(26)
                        .background(
                            PaperSurfaceView(
                                paper: paper,
                                lineHeight: FontSchemeResolver.lineHeightStep(for: font),
                                topInset: 88,
                                leftMarginX: 26
                            )
                            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                        )
                        .overlay {
                            StickerCanvasOverlay(
                                placements: (document.decorations ?? []).map { DecorationPlacementSnapshot(placement: $0) },
                                pageIndex: 0,
                                isInteractive: false
                            )
                            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radii.paper))
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.paper)
                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.7)
                        )
                        .analogPaperShadow()
                    }
                    .padding(DesignTokens.Spacing.md)
                    .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
                    .frame(maxWidth: .infinity)
                }
            }

            // Bottom Ritual Action Bar
            VStack(spacing: DesignTokens.Spacing.xs) {
                if !capsuleState.isTimeLocked {
                    Button {
                        showingEnvelopeFlow = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isSealed ? "seal.fill" : "envelope.badge.shield.half.filled")
                                .font(.system(size: 15))
                            Text(LocalizedStringKey(isSealed ? "letters.action.customize_envelope" : "letters.action.seal_envelope"))
                                .font(DesignTokens.Typography.uiCallout.weight(.medium))
                        }
                        .foregroundStyle(DesignTokens.Colors.paperIvory)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                                .fill(DesignTokens.Colors.vintageBurgundy)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .padding(.top, DesignTokens.Spacing.xs)
                }

                HStack {
                    if !capsuleState.isTimeLocked {
                        toolbarButton(icon: "pencil", key: "journal.action.edit") {
                            router.presentEditor(for: document)
                        }
                        Spacer()
                    }
                    toolbarButton(
                        icon: isFavorite ? "heart.fill" : "heart",
                        key: "journal.action.favorite",
                        tint: isFavorite ? DesignTokens.Colors.vintageBurgundy : DesignTokens.Colors.inkPrimaryUI
                    ) {
                        document.isFavorite.toggle()
                        isFavorite = document.isFavorite
                        try? environment.documentRepository.save()
                        router.notifyDataChanged()
                    }
                    if !capsuleState.isTimeLocked {
                        Spacer()
                        toolbarButton(icon: "square.and.arrow.up", key: "editor.action.export") {
                            showingExportSheet = true
                        }
                    }
                    Spacer()
                    toolbarButton(icon: "trash", key: "editor.action.delete", tint: DesignTokens.Colors.destructiveRust) {
                        showingDeleteConfirm = true
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.lg)
                .padding(.bottom, DesignTokens.Spacing.xs)
            }
            .background(
                DesignTokens.Colors.surfaceElevated
                    .overlay(alignment: .top) {
                        Rectangle().fill(DesignTokens.Colors.hairlineDivider).frame(height: 0.6)
                    }
            )
        }
        .background(DesignTokens.Colors.deskBackground.ignoresSafeArea())
        .navigationTitle(Text("letters.preview.title"))
        .navigationBarTitleDisplayMode(.inline)
        .onPreferenceChange(LetterWidthPrefKey.self) { w in
            if w > 100 {
                measuredPaperWidth = min(w - 32, DesignTokens.Spacing.maxEditorialWidth)
            }
        }
        .onAppear {
            isFavorite = document.isFavorite
        }
        .onChange(of: router.dataRevision) { _, _ in
            isFavorite = document.isFavorite
            refreshToken &+= 1
        }
        .sheet(isPresented: $showingEnvelopeFlow) {
            EnvelopeCustomizationView(
                document: document,
                environment: environment,
                router: router,
                onSealedAndRequestExport: {
                    showingEnvelopeFlow = false
                    if !FutureLetterState.evaluate(unlockAt: document.letterMetadata?.unlockAt).isTimeLocked {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            showingExportSheet = true
                        }
                    }
                }
            )
        }
        .sheet(isPresented: $showingExportSheet) {
            CorrespondenceExportSheet(document: document, environment: environment)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .alert(String(localized: "future_letter.open_early.title"), isPresented: $showingOpenEarlyConfirm) {
            Button(String(localized: "editor.action.cancel"), role: .cancel) {}
            Button(String(localized: "future_letter.open_early.confirm")) {
                document.letterMetadata?.unlockAt = nil
                FutureLetterNotificationService.cancelReminder(for: document.id)
                try? environment.documentRepository.save()
                environment.typewriterEngine.soundEngine.play(.paperEject, volumeScale: 0.75)
                environment.typewriterEngine.hapticEngine.play(.completion)
                router.notifyDataChanged()
                refreshToken &+= 1
            }
        } message: {
            Text("future_letter.open_early.message")
        }
        .alert(String(localized: "drafts.delete.confirm.title"), isPresented: $showingDeleteConfirm) {
            Button(String(localized: "editor.action.cancel"), role: .cancel) {}
            Button(String(localized: "editor.action.delete"), role: .destructive) {
                FutureLetterNotificationService.cancelReminder(for: document.id)
                try? environment.documentRepository.delete(document)
                router.notifyDataChanged()
                dismiss()
            }
        } message: {
            Text("drafts.delete.confirm.message")
        }
    }

    private func timeCapsuleCurtain(meta: LetterMetadata, unlockDate: Date) -> some View {
        let envelope = catalog.envelope(id: meta.envelopeID)
        let seal = catalog.waxSeal(id: meta.waxSealID)
        let stamp = meta.stampID.map { catalog.stamp(id: $0) }
        let formattedUnlock = unlockDate.formatted(date: .long, time: .omitted)

        return VStack(spacing: DesignTokens.Spacing.lg) {
            VintageEnvelopeView(
                envelope: envelope,
                waxSeal: seal,
                stamp: stamp,
                recipient: meta.recipient,
                isSealed: true
            )
            .frame(maxWidth: 330)
            .padding(.top, DesignTokens.Spacing.xl)

            VStack(spacing: 8) {
                Text("future_letter.sealed.title")
                    .font(DesignTokens.Typography.editorialTitle)
                    .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)

                Text(formattedUnlock)
                    .font(DesignTokens.Typography.monoCaption)
                    .tracking(1.1)
                    .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.vintageBurgundy.opacity(0.12))
                    )

                Text("future_letter.sealed.subtitle")
                    .font(DesignTokens.Typography.uiCaption)
                    .foregroundStyle(DesignTokens.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DesignTokens.Spacing.lg)
            }

            Button {
                showingOpenEarlyConfirm = true
            } label: {
                Text("future_letter.action.open_early")
                    .font(DesignTokens.Typography.uiCaption.weight(.medium))
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(DesignTokens.Colors.surfaceElevated)
                            .overlay(
                                Capsule()
                                    .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.9)
                            )
                    )
            }
            .buttonStyle(.plain)
            .padding(.top, DesignTokens.Spacing.sm)
        }
        .padding(DesignTokens.Spacing.lg)
        .frame(maxWidth: DesignTokens.Spacing.maxEditorialWidth)
        .frame(maxWidth: .infinity)
    }

    private func toolbarButton(
        icon: String,
        key: String,
        tint: Color = DesignTokens.Colors.inkPrimaryUI,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 16))
                Text(LocalizedStringKey(key)).font(DesignTokens.Typography.monoCaption)
            }
            .foregroundStyle(tint)
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        return formatter.string(from: document.documentDate).uppercased()
    }
}

private struct LetterWidthPrefKey: PreferenceKey {
    static var defaultValue: CGFloat = 340
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// MARK: - Envelope & Wax Seal Ritual Screen

private enum EnvelopePickerTab: String, CaseIterable {
    case envelope
    case waxSeal
    case stamp
}

struct EnvelopeCustomizationView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let document: Document
    let environment: AppEnvironment
    let router: AppRouter
    let onSealedAndRequestExport: () -> Void

    @State private var selectedEnvelopeID: String = "env_kraft_classic"
    @State private var selectedWaxSealID: String = "seal_burgundy_rose"
    @State private var selectedStampID: String = "stamp_botanical_fern"
    @State private var activeTab: EnvelopePickerTab = .envelope
    @State private var isEnvelopeSealed: Bool = false
    @State private var isTimeCapsuleEnabled: Bool = false
    @State private var unlockDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date().addingTimeInterval(86_400 * 30)

    private let catalog = ThemeCatalog.shared

    var body: some View {
        let envelope = catalog.envelope(id: selectedEnvelopeID)
        let seal = catalog.waxSeal(id: selectedWaxSealID)
        let stamp = catalog.stamp(id: selectedStampID)
        let recipient = document.letterMetadata?.recipient ?? ""

        NavigationStack {
            VStack(spacing: DesignTokens.Spacing.md) {
                // Interactive Folding & Wax-Sealing Envelope Stage
                VintageEnvelopeView(
                    envelope: envelope,
                    waxSeal: seal,
                    stamp: stamp,
                    recipient: recipient,
                    isSealed: isEnvelopeSealed,
                    showLetterPeeking: true
                )
                .frame(maxWidth: 340)
                .padding(.horizontal, DesignTokens.Spacing.lg)
                .padding(.top, DesignTokens.Spacing.lg)
                .animation(
                    reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.78),
                    value: isEnvelopeSealed
                )

                // 3-tab selector (Envelope / Wax Seal / Stamp)
                Picker("", selection: $activeTab) {
                    Text("letters.envelope.tab.envelope").tag(EnvelopePickerTab.envelope)
                    Text("letters.envelope.tab.seal").tag(EnvelopePickerTab.waxSeal)
                    Text("letters.envelope.tab.stamp").tag(EnvelopePickerTab.stamp)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, DesignTokens.Spacing.md)

                // Active Asset Strip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: DesignTokens.Spacing.md) {
                        switch activeTab {
                        case .envelope:
                            ForEach(catalog.envelopes) { item in
                                let selected = item.id == selectedEnvelopeID
                                Button {
                                    selectedEnvelopeID = item.id
                                    environment.typewriterEngine.hapticEngine.play(.keyStrike)
                                } label: {
                                    VStack(spacing: 6) {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color(hex: item.bodyHex))
                                            .frame(width: 74, height: 50)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 6)
                                                    .stroke(selected ? DesignTokens.Colors.warmBrown : Color(hex: item.strokeHex), lineWidth: selected ? 2.2 : 1)
                                            )
                                        Text(LocalizedStringKey(item.localizedNameKey))
                                            .font(DesignTokens.Typography.uiCaption)
                                            .foregroundStyle(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                                    }
                                }
                                .buttonStyle(.plain)
                            }

                        case .waxSeal:
                            ForEach(catalog.waxSeals) { item in
                                let selected = item.id == selectedWaxSealID
                                Button {
                                    selectedWaxSealID = item.id
                                    environment.typewriterEngine.hapticEngine.play(.keyStrike)
                                } label: {
                                    VStack(spacing: 6) {
                                        VintageWaxSealView(seal: item, size: 54)
                                            .padding(4)
                                            .background(
                                                Circle()
                                                    .stroke(selected ? DesignTokens.Colors.warmBrown : Color.clear, lineWidth: 2)
                                            )
                                        Text(LocalizedStringKey(item.localizedNameKey))
                                            .font(DesignTokens.Typography.uiCaption)
                                            .foregroundStyle(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                                    }
                                }
                                .buttonStyle(.plain)
                            }

                        case .stamp:
                            ForEach(catalog.stamps) { item in
                                let selected = item.id == selectedStampID
                                Button {
                                    selectedStampID = item.id
                                    environment.typewriterEngine.hapticEngine.play(.keyStrike)
                                } label: {
                                    VStack(spacing: 6) {
                                        VintageStampView(stamp: item, width: 52)
                                            .padding(4)
                                            .background(
                                                RoundedRectangle(cornerRadius: 6)
                                                    .stroke(selected ? DesignTokens.Colors.warmBrown : Color.clear, lineWidth: 2)
                                            )
                                        Text(LocalizedStringKey(item.localizedNameKey))
                                            .font(DesignTokens.Typography.uiCaption)
                                            .foregroundStyle(selected ? DesignTokens.Colors.warmBrown : DesignTokens.Colors.secondaryText)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, DesignTokens.Spacing.md)
                    .padding(.vertical, DesignTokens.Spacing.xs)
                }

                // Optional "Write to Future Self" Time Capsule sealing toggle
                VStack(spacing: DesignTokens.Spacing.xs) {
                    Toggle(isOn: $isTimeCapsuleEnabled) {
                        HStack(spacing: 6) {
                            Image(systemName: "hourglass")
                                .font(.system(size: 13))
                                .foregroundStyle(DesignTokens.Colors.vintageBurgundy)
                            Text("future_letter.toggle.label")
                                .font(DesignTokens.Typography.uiCallout)
                                .foregroundStyle(DesignTokens.Colors.inkPrimaryUI)
                        }
                    }
                    .tint(DesignTokens.Colors.vintageBurgundy)

                    if isTimeCapsuleEnabled {
                        DatePicker(
                            String(localized: "future_letter.picker.unlock_date"),
                            selection: $unlockDate,
                            in: (Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date().addingTimeInterval(86_400))...,
                            displayedComponents: [.date]
                        )
                        .font(DesignTokens.Typography.uiCaption)
                        .tint(DesignTokens.Colors.warmBrown)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                        .fill(DesignTokens.Colors.surfaceElevated)
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radii.card, style: .continuous)
                                .stroke(DesignTokens.Colors.hairlineDivider, lineWidth: 0.8)
                        )
                )
                .padding(.horizontal, DesignTokens.Spacing.md)

                Spacer()

                Button {
                    sealLetterAndComplete()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "seal.fill")
                            .font(.system(size: 16))
                        Text("letters.envelope.action.seal_complete")
                            .font(DesignTokens.Typography.uiBody.weight(.medium))
                    }
                    .foregroundStyle(DesignTokens.Colors.paperIvory)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(
                        RoundedRectangle(cornerRadius: DesignTokens.Radii.button, style: .continuous)
                            .fill(DesignTokens.Colors.vintageBurgundy)
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, DesignTokens.Spacing.md)
                .padding(.bottom, DesignTokens.Spacing.md)
            }
            .background(DesignTokens.Colors.deskBackground)
            .navigationTitle(Text("letters.envelope.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "editor.action.cancel")) {
                        dismiss()
                    }
                    .foregroundStyle(DesignTokens.Colors.warmBrown)
                }
            }
            .onAppear {
                if let meta = document.letterMetadata {
                    selectedEnvelopeID = meta.envelopeID
                    selectedWaxSealID = meta.waxSealID
                    selectedStampID = meta.stampID ?? "stamp_botanical_fern"
                    isEnvelopeSealed = (meta.sealedAt != nil)
                    if let existingUnlock = meta.unlockAt, existingUnlock > Date() {
                        isTimeCapsuleEnabled = true
                        unlockDate = existingUnlock
                    }
                }
            }
        }
    }

    private func sealLetterAndComplete() {
        if document.letterMetadata == nil {
            document.letterMetadata = LetterMetadata(documentID: document.id, document: document)
        }
        document.letterMetadata?.envelopeID = selectedEnvelopeID
        document.letterMetadata?.waxSealID = selectedWaxSealID
        document.letterMetadata?.stampID = selectedStampID
        document.letterMetadata?.sealedAt = Date()
        if isTimeCapsuleEnabled {
            let scheduledDate = max(
                Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date().addingTimeInterval(86_400),
                unlockDate
            )
            document.letterMetadata?.unlockAt = scheduledDate
            let docID = document.id
            let docTitle = document.title
            Task {
                _ = await FutureLetterNotificationService.scheduleUnlockReminder(
                    documentID: docID,
                    title: docTitle,
                    unlockDate: scheduledDate
                )
            }
        } else {
            document.letterMetadata?.unlockAt = nil
            FutureLetterNotificationService.cancelReminder(for: document.id)
        }
        document.status = .completed
        document.updatedAt = Date()
        try? environment.documentRepository.save()
        router.notifyDataChanged()

        isEnvelopeSealed = true
        environment.typewriterEngine.soundEngine.play(.waxSealStamp, volumeScale: 0.95)
        environment.typewriterEngine.hapticEngine.play(.completion)

        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.25 : 0.65)) {
            onSealedAndRequestExport()
        }
    }
}
