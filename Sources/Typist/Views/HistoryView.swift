import SwiftUI

// MARK: - Theme System

/// Dual-palette theme that follows macOS system appearance by default.
/// The user can temporarily toggle the theme via the in-app button,
/// but any macOS system appearance change resets the override.
private struct TypistTheme {
    let outer: Color
    let panel: Color
    let text: Color
    let text2: Color
    let muted: Color
    let card: Color
    let border: Color
    let divider: Color
    let highlight: Color
    let hover: Color
    let rowHover: Color
    let mob: Color
    let mobBorder: Color
    let getApp: Color
    let getAppHover: Color
    let input: Color
    let inputBorder: Color
    let menu: Color
    let topLevel: Color
    let badgeBg: Color
    let badgeText: Color

    static let light = TypistTheme(
        outer: Color(red: 0.918, green: 0.902, blue: 0.871),
        panel: Color(red: 0.992, green: 0.988, blue: 0.980),
        text: Color(red: 0.129, green: 0.118, blue: 0.098),
        text2: Color(red: 0.478, green: 0.455, blue: 0.416),
        muted: Color(red: 0.604, green: 0.584, blue: 0.545),
        card: Color(red: 0.965, green: 0.953, blue: 0.925),
        border: Color(red: 0.918, green: 0.894, blue: 0.847),
        divider: Color(red: 0.925, green: 0.918, blue: 0.894),
        highlight: Color(red: 0.906, green: 0.882, blue: 0.835),
        hover: Color(red: 0.890, green: 0.867, blue: 0.824),
        rowHover: Color(red: 0.957, green: 0.945, blue: 0.918),
        mob: Color(red: 0.957, green: 0.941, blue: 0.910),
        mobBorder: Color(red: 0.894, green: 0.867, blue: 0.816),
        getApp: Color(red: 0.902, green: 0.878, blue: 0.831),
        getAppHover: Color(red: 0.867, green: 0.839, blue: 0.784),
        input: Color.white,
        inputBorder: Color(red: 0.886, green: 0.867, blue: 0.824),
        menu: Color.white,
        topLevel: Color(red: 0.290, green: 0.275, blue: 0.247),
        badgeBg: Color(red: 0.925, green: 0.882, blue: 0.984),
        badgeText: Color(red: 0.486, green: 0.361, blue: 0.859)
    )

    static let dark = TypistTheme(
        outer: Color(red: 0.082, green: 0.075, blue: 0.063),
        panel: Color(red: 0.125, green: 0.114, blue: 0.090),
        text: Color(red: 0.925, green: 0.906, blue: 0.859),
        text2: Color(red: 0.643, green: 0.612, blue: 0.557),
        muted: Color(red: 0.522, green: 0.494, blue: 0.439),
        card: Color(red: 0.161, green: 0.145, blue: 0.114),
        border: Color(red: 0.216, green: 0.196, blue: 0.165),
        divider: Color(red: 0.184, green: 0.165, blue: 0.133),
        highlight: Color(red: 0.227, green: 0.208, blue: 0.169),
        hover: Color(red: 0.188, green: 0.169, blue: 0.137),
        rowHover: Color(red: 0.165, green: 0.149, blue: 0.125),
        mob: Color(red: 0.161, green: 0.145, blue: 0.114),
        mobBorder: Color(red: 0.220, green: 0.200, blue: 0.169),
        getApp: Color(red: 0.220, green: 0.200, blue: 0.169),
        getAppHover: Color(red: 0.259, green: 0.235, blue: 0.196),
        input: Color(red: 0.165, green: 0.149, blue: 0.125),
        inputBorder: Color(red: 0.227, green: 0.208, blue: 0.176),
        menu: Color(red: 0.169, green: 0.153, blue: 0.125),
        topLevel: Color(red: 0.788, green: 0.761, blue: 0.710),
        badgeBg: Color(red: 0.196, green: 0.165, blue: 0.278),
        badgeText: Color(red: 0.725, green: 0.639, blue: 0.941)
    )
}

// MARK: - Main Dashboard View

struct HistoryView: View {
    @ObservedObject var controller: TypistController
    @StateObject private var playback = AudioPlaybackService()
    @Environment(\.colorScheme) private var systemColorScheme

    @State private var selectedSection: DashboardSection = .home
    @State private var soonFeature: DashboardSection?
    @State private var searchText = ""
    @State private var searchOpen = false
    @State private var sidebarOpen = true
    @State private var selectedRowID: UUID?
    @State private var hoveredRowID: UUID?
    @State private var showMobileCard = true
    @State private var showVoiceCard = true
    @State private var themeOverride: ColorScheme?

    // Modals
    @State private var activeModal: ModalType?
    @State private var feedbackText = ""
    @State private var profileName = "Chandrakanth"
    @State private var tempProfileName = ""

    // Context menu
    @State private var contextMenuRowID: UUID?

    // Toast
    @State private var toastMessage: String?
    @State private var toastWorkItem: DispatchWorkItem?

    private var effectiveScheme: ColorScheme {
        themeOverride ?? systemColorScheme
    }

    private var theme: TypistTheme {
        effectiveScheme == .dark ? .dark : .light
    }

    private var sessions: [DictationSession] {
        let allSessions = controller.sessionStore.sessions
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allSessions }
        return allSessions.filter { $0.displayTranscript.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                topBar
                HStack(spacing: 0) {
                    sidebar
                    mainContentPanel
                }
            }
            .background(theme.outer)

            // Modals overlay
            if let modal = activeModal {
                modalOverlay(modal)
            }

            // Toast
            if let msg = toastMessage {
                VStack {
                    Spacer()
                    Text(msg)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color(red: 0.129, green: 0.118, blue: 0.098), in: RoundedRectangle(cornerRadius: 10))
                        .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                        .padding(.bottom, 26)
                }
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.2), value: toastMessage)
            }
        }
        .frame(minWidth: 1060, minHeight: 640)
        .ignoresSafeArea()
        .onChange(of: systemColorScheme) { _ in
            themeOverride = nil
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            HStack(spacing: 8) {
                // Space for native traffic light buttons (traffic lights are at x ~12 to 66)
                Spacer().frame(width: 58)

                Button { withAnimation(.easeInOut(duration: 0.22)) { sidebarOpen.toggle() } } label: {
                    Image(systemName: "sidebar.left")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(theme.topLevel)
                        .frame(width: 28, height: 28)
                        .background(Color.clear)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PointerPlainButtonStyle())
                .focusable(false)
                .help("Toggle sidebar")
            }

            Spacer()

            HStack(spacing: 6) {
                Button { toggleTheme() } label: {
                    Image(systemName: effectiveScheme == .dark ? "sun.max" : "moon")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(theme.topLevel)
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(PointerPlainButtonStyle())
                .focusable(false)
                .help("Toggle theme")

                Button { activeModal = .profile; tempProfileName = profileName } label: {
                    Text(String(profileName.prefix(1)).uppercased())
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(theme.badgeText)
                        .frame(width: 32, height: 32)
                        .background(theme.badgeBg, in: Circle())
                }
                .buttonStyle(PointerPlainButtonStyle())
                .focusable(false)
                .help("Your profile")
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, 20)
        .padding(.top, 2)
        .padding(.bottom, 8)
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Logo
            HStack(spacing: 8) {
                waveformIcon
                    .frame(width: 22, height: 22)
                if sidebarOpen {
                    HStack(spacing: 8) {
                        Text("Typist")
                            .font(.system(size: 20, weight: .bold))
                            .tracking(-0.4)
                        Text("Open Source")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(theme.badgeText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(theme.badgeBg, in: RoundedRectangle(cornerRadius: 6))
                    }
                }
            }
            .foregroundStyle(theme.text)
            .padding(.horizontal, 6)
            .padding(.bottom, 16)
            .padding(.top, 4)

            // Top nav
            VStack(spacing: 2) {
                ForEach(DashboardSection.primary) { section in
                    navButton(section)
                }
            }



            Spacer()

            // Mobile promo card
            if showMobileCard && sidebarOpen {
                mobileCard
                    .padding(.bottom, 10)
            }

            // Bottom nav
            VStack(spacing: 2) {
                ForEach(DashboardSection.secondary) { section in
                    navButton(section)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 4)
        .padding(.bottom, 14)
        .frame(width: sidebarOpen ? 240 : 64)
        .animation(.easeInOut(duration: 0.22), value: sidebarOpen)
    }

    private var waveformIcon: some View {
        HStack(spacing: 2.6) {
            RoundedRectangle(cornerRadius: 1.6).frame(width: 3.2, height: 12)
            RoundedRectangle(cornerRadius: 1.6).frame(width: 3.2, height: 17.5)
            RoundedRectangle(cornerRadius: 1.6).frame(width: 3.2, height: 9.5)
            RoundedRectangle(cornerRadius: 1.6).frame(width: 3.2, height: 15)
        }
        .foregroundStyle(theme.text)
    }

    private func navButton(_ section: DashboardSection) -> some View {
        Button {
            if section == .home {
                selectedSection = .home
            } else if section == .settings {
                WindowCoordinator.shared.showSettings(controller: controller)
            } else {
                comingSoon(section.title, section.soonDescription)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: section.iconName)
                    .font(.system(size: 15, weight: .medium))
                    .frame(width: 19)
                if sidebarOpen {
                    Text(section.title)
                        .font(.system(size: 15, weight: .medium))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(theme.text)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                selectedSection == section ? theme.highlight : Color.clear,
                in: RoundedRectangle(cornerRadius: 9)
            )
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(PointerPlainButtonStyle())
    }

    private var mobileCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Typist on mobile 📱")
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                Button { withAnimation { showMobileCard = false } } label: {
                    Text("−")
                        .font(.system(size: 16))
                        .foregroundStyle(theme.muted)
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(PointerPlainButtonStyle())
            }
            Text("Use Typist on the go with your iPhone or Android")
                .font(.system(size: 12))
                .foregroundStyle(theme.text2)
                .padding(.vertical, 6)
                .fixedSize(horizontal: false, vertical: true)
            Button { comingSoon("Typist for mobile", "Dictate on the go with Typist for iPhone and Android — launching soon.") } label: {
                Text("Get the app")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(theme.getApp, in: RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(PointerPlainButtonStyle())
            .padding(.top, 4)
        }
        .foregroundStyle(theme.text)
        .padding(12)
        .background(theme.mob, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.mobBorder, lineWidth: 1))
    }

    // MARK: - Main Content Panel

    private var mainContentPanel: some View {
        ScrollView {
            HStack(alignment: .top, spacing: 28) {
                // Left column
                VStack(alignment: .leading, spacing: 0) {
                    Text("Welcome back, \(profileName)")
                        .font(.system(size: 24, weight: .semibold))
                        .tracking(-0.3)
                        .foregroundStyle(theme.text)
                        .padding(.bottom, 20)

                    heroCard
                        .padding(.bottom, 28)

                    conversationSection
                }
                .frame(minWidth: 0, maxWidth: .infinity)

                // Right column
                rightRail
                    .frame(width: 260)
            }
            .padding(.horizontal, 32)
            .padding(.top, 28)
            .padding(.bottom, 32)
        }
        .frame(minWidth: 520, maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 22, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 0)
                .fill(theme.panel)
        )
    }

    // MARK: - Hero Card

    private var heroCard: some View {
        ZStack(alignment: .leading) {
            // Background with gradient
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(red: 0.063, green: 0.059, blue: 0.047))

            // Right side radial gradients
            HStack {
                Spacer()
                ZStack {
                    Circle()
                        .fill(RadialGradient(
                            colors: [Color(red: 0.835, green: 0.604, blue: 0.388), .clear],
                            center: .center, startRadius: 0, endRadius: 120
                        ))
                        .frame(width: 240, height: 240)
                        .offset(x: -60, y: -20)

                    Circle()
                        .fill(RadialGradient(
                            colors: [Color(red: 0.184, green: 0.435, blue: 0.471), .clear],
                            center: .center, startRadius: 0, endRadius: 110
                        ))
                        .frame(width: 220, height: 220)
                        .offset(x: 20, y: -30)

                    Circle()
                        .fill(RadialGradient(
                            colors: [Color(red: 0.847, green: 0.522, blue: 0.247), .clear],
                            center: .center, startRadius: 0, endRadius: 100
                        ))
                        .frame(width: 200, height: 200)
                        .offset(x: 40, y: 40)
                }
                .blur(radius: 2)
                .frame(width: 320, height: 300)
                .clipped()
            }

            // Left gradient overlay for text readability
            LinearGradient(
                colors: [
                    Color(red: 0.063, green: 0.059, blue: 0.047),
                    Color(red: 0.063, green: 0.059, blue: 0.047).opacity(0.75),
                    .clear
                ],
                startPoint: .leading,
                endPoint: .trailing
            )

            // Text content
            VStack(alignment: .leading, spacing: 14) {
                Text("Make Typist sound like ")
                    .font(.custom("Georgia", size: 32))
                    .fontWeight(.medium)
                +
                Text("you")
                    .font(.custom("Georgia", size: 32).italic())
                    .fontWeight(.medium)

                Text("Set up different writing styles for different apps.")
                    .font(.system(size: 16))
                    .foregroundStyle(Color(red: 0.812, green: 0.784, blue: 0.737))

                Button { comingSoon("Custom voice styles", "Set up different writing styles for every app you dictate into. We're putting the finishing touches on it.") } label: {
                    Text("Start now")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(red: 0.090, green: 0.082, blue: 0.059))
                        .padding(.horizontal, 22)
                        .padding(.vertical, 11)
                        .background(Color(red: 0.945, green: 0.929, blue: 0.894), in: RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(PointerPlainButtonStyle())
                .focusable(false)
                .padding(.top, 6)
            }
            .foregroundStyle(Color(red: 0.957, green: 0.941, blue: 0.914))
            .padding(.horizontal, 36)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 300)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Conversations Section

    private var conversationSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("TODAY")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(theme.muted)
                Spacer()
                HStack(spacing: 8) {
                    if searchOpen {
                        TextField("Search…", text: $searchText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 14))
                            .frame(width: 200)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(theme.input, in: RoundedRectangle(cornerRadius: 9))
                            .overlay(RoundedRectangle(cornerRadius: 9).stroke(theme.inputBorder, lineWidth: 1))
                    }
                    Button { withAnimation { searchOpen.toggle(); if !searchOpen { searchText = "" } } } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.muted)
                            .frame(width: 34, height: 34)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PointerPlainButtonStyle())
                }
            }
            .padding(.horizontal, 2)
            .padding(.bottom, 6)

            Divider()
                .overlay(theme.divider)

            // Rows
            if sessions.isEmpty {
                emptyState
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(groupedSessions) { group in
                        if group.title != "TODAY" {
                            Text(group.title)
                                .font(.system(size: 14, weight: .bold))
                                .tracking(1.0)
                                .foregroundStyle(theme.muted)
                                .padding(.top, 24)
                                .padding(.bottom, 6)
                                .padding(.horizontal, 2)
                            Divider().overlay(theme.divider)
                        }
                        ForEach(Array(group.sessions.enumerated()), id: \.element.id) { index, session in
                            sessionRow(session, isLast: index == group.sessions.count - 1)
                        }
                    }
                }
            }
        }
    }

    private func sessionRow(_ session: DictationSession, isLast: Bool) -> some View {
        let isSelected = selectedRowID == session.id
        let isHovered = hoveredRowID == session.id
        let showActions = isSelected || isHovered

        return HStack(alignment: .top, spacing: 20) {
            Text(session.createdAt.formatted(date: .omitted, time: .shortened))
                .font(.system(size: 13))
                .foregroundStyle(theme.muted)
                .frame(width: 58, alignment: .leading)
                .padding(.top, 1)

            Text(session.displayTranscript)
                .font(.system(size: 15))
                .lineSpacing(3)
                .foregroundStyle(theme.text)
                .lineLimit(4)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 90) // Stable padding to prevent text jump
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .contentShape(Rectangle()) // Make the whole row area interactive
        .background(
            isSelected ? theme.card : (isHovered ? theme.rowHover : Color.clear),
            in: RoundedRectangle(cornerRadius: 12)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? theme.border : (isHovered ? theme.border.opacity(0.5) : Color.clear), lineWidth: 1)
        )
        .overlay(alignment: .topTrailing) {
            if showActions {
                rowActions(session)
                    .padding(.top, 14)
                    .padding(.trailing, 14)
            }
        }
        .overlay(alignment: .bottom) {
            if !isSelected && !isHovered && !isLast {
                Divider().overlay(theme.divider)
            }
        }
        .onTapGesture {
            selectedRowID = session.id
        }
        .onHover { hovering in
            if hovering {
                hoveredRowID = session.id
            } else if hoveredRowID == session.id {
                hoveredRowID = nil
            }
        }
    }

    private func rowActions(_ session: DictationSession) -> some View {
        HStack(spacing: 6) {
            Button {
                controller.copy(session.cleanedTranscript)
                flash("Copied to clipboard")
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .focusable(false)
            .help("Copy")

            Button {
                activeModal = .feedback
                feedbackText = ""
            } label: {
                Image(systemName: "flag")
                    .font(.system(size: 14, weight: .medium))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .focusable(false)
            .help("Report to improve model")

            Button {
                contextMenuRowID = session.id
                comingSoon("More actions", "Undo AI edit, retry transcript, delete, and extract audio options are coming soon.")
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14, weight: .bold))
                    .rotationEffect(.degrees(90))
                    .frame(width: 30, height: 30)
                    .contentShape(Rectangle())
            }
            .focusable(false)
            .help("More")
        }
        .buttonStyle(PointerPlainButtonStyle())
        .foregroundStyle(theme.text2)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "waveform")
                .font(.system(size: 32))
                .foregroundStyle(theme.muted)
            Text("No conversations yet")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(theme.text)
            Text("Start a dictation from the Typist menu bar item or double-tap Fn.")
                .font(.system(size: 14))
                .foregroundStyle(theme.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 220)
        .padding(40)
    }

    // MARK: - Right Rail

    private var rightRail: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Stats card
            VStack(alignment: .leading, spacing: 14) {
                statRow(value: "\(totalUses)", label: "uses")
                statRow(value: formattedWords, label: "total words")
                statRow(value: "\(averageWPM)", label: "wpm")
                statRow(value: "\(dayStreak)", label: "day streak")
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(red: 0.12, green: 0.11, blue: 0.10))
            .clipShape(RoundedRectangle(cornerRadius: 16))

            // Voice Profile card
            if showVoiceCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("New Voice Profile!")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(theme.text)
                            Text("See changes since 6/19/26")
                                .font(.system(size: 13))
                                .foregroundStyle(theme.text2)
                        }
                        Spacer()
                        Button { withAnimation { showVoiceCard = false } } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(theme.muted)
                                .frame(width: 22, height: 22)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PointerPlainButtonStyle())
                    }
                    .padding(.bottom, 16)

                    Button {
                        comingSoon("Voice Profile reports", "Soon you'll get a full breakdown of how your voice profile has changed over time, with side-by-side comparisons.")
                    } label: {
                        Text("Create new report")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color(red: 0.957, green: 0.600, blue: 0.235), in: RoundedRectangle(cornerRadius: 9))
                    }
                    .buttonStyle(PointerPlainButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 20)
                .background(theme.card, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.border, lineWidth: 1))
            }
        }
    }

    private func statRow(value: String, label: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(value)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color(red: 0.90, green: 0.87, blue: 0.79))
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color(red: 0.61, green: 0.57, blue: 0.51))
        }
    }

    // MARK: - Modals

    @ViewBuilder
    private func modalOverlay(_ modal: ModalType) -> some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture { activeModal = nil }

            switch modal {
            case .soon:
                comingSoonModal
            case .feedback:
                feedbackModal
            case .profile:
                profileModal
            }
        }
    }

    private var comingSoonModal: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("COMING SOON")
                .font(.system(size: 12, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(theme.badgeText)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(theme.badgeBg, in: RoundedRectangle(cornerRadius: 20))

            Text(soonFeature?.title ?? "Feature")
                .font(.custom("Georgia", size: 30).weight(.medium))
                .foregroundStyle(theme.text)
                .padding(.top, 18)
                .padding(.bottom, 12)

            Text(soonFeature?.soonDescription ?? "This feature is coming soon.")
                .font(.system(size: 16))
                .lineSpacing(4)
                .foregroundStyle(theme.text2)
                .padding(.bottom, 26)

            HStack {
                Spacer()
                Button { activeModal = nil } label: {
                    Text("Got it")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.text)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(theme.getApp, in: RoundedRectangle(cornerRadius: 11))
                }
                .buttonStyle(PointerPlainButtonStyle())
            }
        }
        .padding(.horizontal, 32)
        .padding(.top, 32)
        .padding(.bottom, 28)
        .frame(width: 440)
        .background(theme.menu, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(theme.border, lineWidth: 1))
        .shadow(color: .black.opacity(0.32), radius: 35, y: 12)
    }

    private var feedbackModal: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text("Report to Improve Model")
                    .font(.system(size: 26, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(theme.text)
                Spacer()
                Button { activeModal = nil } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(theme.muted)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PointerPlainButtonStyle())
            }

            Text("Thanks for the feedback to help improve our model. If you'd like a reply, please visit our Help Center.")
                .font(.system(size: 17))
                .lineSpacing(4)
                .foregroundStyle(theme.text2)
                .padding(.top, 12)
                .padding(.bottom, 22)

            TextEditor(text: $feedbackText)
                .font(.system(size: 17))
                .lineSpacing(4)
                .frame(minHeight: 170)
                .padding(16)
                .background(theme.input, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.inputBorder, lineWidth: 1))
                .scrollContentBackground(.hidden)

            Button {
                guard !feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                activeModal = nil
                flash("Thanks — your feedback was sent")
            } label: {
                Text("Send feedback")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 14)
                    .background(
                        feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? Color(red: 0.655, green: 0.635, blue: 0.604)
                            : Color(red: 0.184, green: 0.173, blue: 0.157),
                        in: RoundedRectangle(cornerRadius: 12)
                    )
            }
            .buttonStyle(PointerPlainButtonStyle())
            .padding(.top, 20)
        }
        .padding(.horizontal, 32)
        .padding(.top, 30)
        .padding(.bottom, 32)
        .frame(width: 540)
        .background(theme.menu, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(theme.border, lineWidth: 1))
        .shadow(color: .black.opacity(0.32), radius: 35, y: 12)
    }

    private var profileModal: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text("Your profile")
                    .font(.system(size: 26, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(theme.text)
                Spacer()
                Button { activeModal = nil } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(theme.muted)
                        .frame(width: 30, height: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PointerPlainButtonStyle())
            }
            .padding(.bottom, 22)

            // Avatar
            HStack(spacing: 18) {
                Text(String(tempProfileName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1)).uppercased())
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.badgeText)
                    .frame(width: 76, height: 76)
                    .background(theme.badgeBg, in: Circle())

                Button { comingSoon("Photo upload", "Profile photo upload is coming soon.") } label: {
                    Text("Change photo")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(theme.text)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(theme.getApp, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(PointerPlainButtonStyle())
            }
            .padding(.bottom, 24)

            Text("Display name")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(theme.text2)
                .padding(.bottom, 8)

            TextField("Your name", text: $tempProfileName)
                .textFieldStyle(.plain)
                .font(.system(size: 17))
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(theme.input, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.inputBorder, lineWidth: 1))
                .padding(.bottom, 26)

            HStack {
                Spacer()
                Button { activeModal = nil } label: {
                    Text("Cancel")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.text2)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                }
                .buttonStyle(PointerPlainButtonStyle())

                Button {
                    let name = tempProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
                    profileName = name.isEmpty ? "there" : name
                    activeModal = nil
                } label: {
                    Text("Save")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 26)
                        .padding(.vertical, 12)
                        .background(Color(red: 0.957, green: 0.600, blue: 0.235), in: RoundedRectangle(cornerRadius: 11))
                }
                .buttonStyle(PointerPlainButtonStyle())
            }
        }
        .padding(.horizontal, 32)
        .padding(.top, 30)
        .padding(.bottom, 32)
        .frame(width: 440)
        .background(theme.menu, in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(theme.border, lineWidth: 1))
        .shadow(color: .black.opacity(0.32), radius: 35, y: 12)
    }

    // MARK: - Helpers

    private func toggleTheme() {
        themeOverride = (effectiveScheme == .dark) ? .light : .dark
    }

    private func comingSoon(_ title: String, _ desc: String) {
        // Find matching section for the title, or create a temporary one
        if let section = DashboardSection.allCases.first(where: { $0.title == title }) {
            soonFeature = section
        } else {
            soonFeature = .help // fallback
        }
        activeModal = .soon
    }

    private func flash(_ message: String) {
        toastWorkItem?.cancel()
        toastMessage = message
        let work = DispatchWorkItem { [self] in
            withAnimation { self.toastMessage = nil }
        }
        toastWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: work)
    }

    private var groupedSessions: [SessionGroup] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: sessions) { session in
            session.groupTitle(calendar: calendar)
        }
        let order = ["TODAY", "YESTERDAY"]

        return groups
            .map { title, sessions in
                SessionGroup(
                    title: title,
                    sessions: sessions.sorted { $0.createdAt > $1.createdAt }
                )
            }
            .sorted { lhs, rhs in
                let lhsIndex = order.firstIndex(of: lhs.title) ?? Int.max
                let rhsIndex = order.firstIndex(of: rhs.title) ?? Int.max
                if lhsIndex != rhsIndex { return lhsIndex < rhsIndex }
                return (lhs.sessions.first?.createdAt ?? .distantPast) > (rhs.sessions.first?.createdAt ?? .distantPast)
            }
    }

    private var successfulSessions: [DictationSession] {
        controller.sessionStore.sessions.filter { session in
            session.wordCount >= 1 && (session.pasteStatus == .pasted || session.pasteStatus == .clipboardOnly || session.pasteStatus == .notRequested)
        }
    }

    private var totalUses: Int {
        successfulSessions.count
    }

    private var totalWords: Int {
        successfulSessions.reduce(0) { $0 + $1.wordCount }
    }

    private var formattedWords: String {
        let words = totalWords
        if words >= 1000 {
            let k = Double(words) / 1000.0
            return String(format: "%.1fK", k)
        }
        return "\(words)"
    }

    private var averageWPM: Int {
        let totalSeconds = successfulSessions.reduce(0.0) { $0 + $1.durationSeconds }
        guard totalSeconds > 0 else { return 0 }
        let words = totalWords
        return Int(round((Double(words) / totalSeconds) * 60))
    }

    private var dayStreak: Int {
        let calendar = Calendar.current
        let days = Set(successfulSessions.map {
            calendar.startOfDay(for: $0.createdAt)
        })
        guard !days.isEmpty else { return 0 }

        var streak = 0
        var current = calendar.startOfDay(for: Date())
        
        // If they didn't dictate today but did dictate yesterday, start counting from yesterday
        if !days.contains(current) {
            if let yesterday = calendar.date(byAdding: .day, value: -1, to: current), days.contains(yesterday) {
                current = yesterday
            } else {
                return 0
            }
        }
        
        while days.contains(current) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: current) else {
                break
            }
            current = previous
        }
        return streak
    }
}

// MARK: - Supporting Types

private enum ModalType {
    case soon
    case feedback
    case profile
}

private enum DashboardSection: String, Identifiable, CaseIterable {
    case home
    case insights
    case dictionary
    case snippets
    case style
    case transforms
    case scratchpad
    case invite
    case refer
    case settings
    case help
    case notifications
    case profile
    case voiceProfile
    case mobile
    case flags
    case actions

    var id: String { rawValue }

    static let primary: [DashboardSection] = [
        .home, .insights, .dictionary, .snippets, .style, .transforms, .scratchpad
    ]

    static let secondary: [DashboardSection] = [.invite, .refer, .settings, .help]

    var title: String {
        switch self {
        case .home: "Home"
        case .insights: "Insights"
        case .dictionary: "Dictionary"
        case .snippets: "Snippets"
        case .style: "Style"
        case .transforms: "Transforms"
        case .scratchpad: "Scratchpad"
        case .invite: "Invite your team"
        case .refer: "Refer a friend"
        case .settings: "Settings"
        case .help: "Help"
        case .notifications: "Notifications"
        case .profile: "Profile"
        case .voiceProfile: "Voice profile"
        case .mobile: "Mobile app"
        case .flags: "Flags"
        case .actions: "Actions"
        }
    }

    var iconName: String {
        switch self {
        case .home: "square.grid.2x2"
        case .insights: "chart.bar"
        case .dictionary: "book"
        case .snippets: "scissors"
        case .style: "textformat"
        case .transforms: "wand.and.stars"
        case .scratchpad: "doc.text"
        case .invite: "person.2"
        case .refer: "gift"
        case .settings: "gearshape"
        case .help: "questionmark.circle"
        case .notifications: "bell"
        case .profile: "person.circle"
        case .voiceProfile: "waveform"
        case .mobile: "iphone"
        case .flags: "flag"
        case .actions: "ellipsis"
        }
    }

    var soonDescription: String {
        switch self {
        case .insights: "See your words, speaking speed, and streaks visualized over time."
        case .dictionary: "Teach Typist the names, jargon, and spellings that are unique to you."
        case .snippets: "Save reusable phrases and drop them into any app by voice."
        case .style: "Fine-tune tone and formatting rules for each app you write in."
        case .transforms: "Turn raw dictation into polished text with a single command."
        case .scratchpad: "A quick space to capture and clean up dictated notes."
        case .invite: "Bring teammates onto Typist and share dictionaries and styles."
        case .refer: "Share Typist with friends and earn rewards when they join."
        case .help: "Guides, FAQs, and support are on the way."
        case .settings: "Manage your account, shortcuts, and privacy preferences."
        default: "This feature is coming soon."
        }
    }
}

private struct SessionGroup: Identifiable {
    let title: String
    let sessions: [DictationSession]
    var id: String { title }
}

private extension DictationSession {
    var displayTranscript: String {
        let cleaned = cleanedTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.isEmpty { return cleaned.humanizedTranscript }

        let raw = rawTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        if !raw.isEmpty { return raw.humanizedTranscript }

        if let errorMessage, !errorMessage.isEmpty { return errorMessage }
        return "Recording in progress..."
    }

    var wordCount: Int {
        let transcript = displayTranscript
        if transcript == "No speech detected" || transcript == "Recording in progress..." {
            return 0
        }
        return transcript.split { $0.isWhitespace || $0.isNewline }.count
    }

    func groupTitle(calendar: Calendar) -> String {
        if calendar.isDateInToday(createdAt) { return "TODAY" }
        if calendar.isDateInYesterday(createdAt) { return "YESTERDAY" }
        return createdAt.formatted(.dateTime.month(.wide).day().year())
            .uppercased()
    }
}

private extension String {
    var humanizedTranscript: String {
        let normalized = trimmingCharacters(in: .whitespacesAndNewlines)
        switch normalized.lowercased() {
        case "[blank_audio]", "blank_audio":
            return "No speech detected"
        case "[speaking in foreign language]", "speaking in foreign language":
            return "Speech detected in another language"
        default:
            return normalized
        }
    }
}
