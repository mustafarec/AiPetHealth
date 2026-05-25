import SwiftUI

struct JournalView: View {
    @EnvironmentObject var subscriptionState: SubscriptionState
    @StateObject private var viewModel = JournalViewModel()

    private let freeEntryLimit = 2

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.entries.isEmpty {
                    ContentUnavailableView(
                        "No Journal Entries",
                        systemImage: "book.closed",
                        description: Text("Your completed triage results will appear here.")
                    )
                } else {
                    List {
                        if subscriptionState.isSubscribed {
                            fullHistoryList
                        } else {
                            limitedHistoryList
                        }
                    }
                }
            }
            .navigationTitle("Journal")
            .safeAreaInset(edge: .bottom) {
                if !viewModel.entries.isEmpty && !subscriptionState.isSubscribed
                    && viewModel.entries.count > freeEntryLimit {
                    UpgradeCTA(
                        subscriptionState: subscriptionState,
                        for: .unlimitedHistory,
                        headline: "Unlock Full History",
                        subtitle: "See all \(viewModel.entries.count) entries and trends",
                        style: .banner
                    )
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
            }
        }
    }

    private var fullHistoryList: some View {
        ForEach(viewModel.groupedEntries, id: \.0) { (date, entries) in
            Section(header: Text(date, style: .date)) {
                ForEach(entries) { entry in
                    NavigationLink {
                        TriageResultView(
                            viewModel: AnalyzeViewModel(),
                            result: entry
                        )
                    } label: {
                        JournalEntryRow(result: entry)
                    }
                }
            }
        }
        .onDelete { indexSet in
            viewModel.removeEntry(at: indexSet)
        }
    }

    private var limitedHistoryList: some View {
        Group {
            ForEach(viewModel.groupedEntries.prefix(1), id: \.0) { (date, entries) in
                Section(header: Text(date, style: .date)) {
                    ForEach(entries.prefix(freeEntryLimit)) { entry in
                        NavigationLink {
                            TriageResultView(
                                viewModel: AnalyzeViewModel(),
                                result: entry
                            )
                        } label: {
                            JournalEntryRow(result: entry)
                        }
                    }
                }
            }

            if viewModel.entries.count > freeEntryLimit {
                Section {
                    Button {
                        subscriptionState.showPaywall = true
                    } label: {
                        HStack {
                            Image(systemName: "lock.fill")
                                .foregroundColor(.secondary)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(viewModel.entries.count - freeEntryLimit) more entries locked")
                                    .font(.subheadline)
                                Text("Upgrade to Premium to view your full history")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct JournalEntryRow: View {
    let result: TriageResult

    var body: some View {
        HStack(spacing: 12) {
            RiskLevelBadge(level: result.riskLevel, iconOnly: true)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 4) {
                Text(result.riskLevel.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(result.signals.map(\.signal).prefix(2).joined(separator: ", "))
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }
}
