//
//  CeremonyCalendarView.swift
//  Untitled20
//

import SwiftUI

struct CeremonyCalendarView: View {
    @EnvironmentObject private var store: CeremonyStore
    @Binding var path: NavigationPath

    @State private var displayedMonth = Calendar.current.startOfMonth(for: Date())
    @State private var selectedDate = Calendar.current.startOfDay(for: Date())
    @State private var hasInitialisedSelection = false

    private let weekdays = ["S", "M", "T", "W", "T", "F", "S"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    private let calendar = Calendar.current

    private var monthTitle: String {
        displayedMonth.formatted(.dateTime.month(.wide).year())
    }

    private var selectedDayTitle: String {
        selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    private var ceremoniesOnSelectedDay: [Ceremony] {
        store.ceremonies
            .filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
            .sorted { $0.scheduledStart < $1.scheduledStart }
    }

    private var monthDates: [Date?] {
        guard let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: displayedMonth)),
              let dayRange = calendar.range(of: .day, in: .month, for: firstDay)
        else { return Array(repeating: nil, count: 42) }

        let leadingDays = (calendar.component(.weekday, from: firstDay) - 1 + 7) % 7
        return (0..<42).map { index in
            let day = index - leadingDays + 1
            guard day >= 1, day <= dayRange.count else { return nil }
            return calendar.date(byAdding: .day, value: day - 1, to: firstDay)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Ceremony calendar")
                    .font(Theme.serif(.largeTitle, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 14)
                    .padding(.bottom, 24)

                monthNavigation
                    .padding(.bottom, 24)

                HStack(spacing: 0) {
                    ForEach(Array(weekdays.enumerated()), id: \.offset) { _, day in
                        Text(day)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.inkSoft)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, 10)

                LazyVGrid(columns: columns, spacing: 0) {
                    ForEach(Array(monthDates.enumerated()), id: \.offset) { _, date in
                        if let date {
                            dayButton(date)
                        } else {
                            Color.clear
                                .frame(height: 72)
                                .accessibilityHidden(true)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text(selectedDayTitle)
                        .font(Theme.serif(.title, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .padding(.bottom, 2)

                    if ceremoniesOnSelectedDay.isEmpty {
                        Text("No ceremonies scheduled.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.inkSoft)
                            .padding(.vertical, 16)
                    } else {
                        ForEach(ceremoniesOnSelectedDay) { ceremony in
                            ceremonyRow(ceremony)
                        }
                    }
                }
                .padding(.top, 34)
                .padding(.bottom, 30)
            }
            .padding(.horizontal, 22)
        }
        .background(Theme.ivory.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.ivory, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .onAppear(perform: selectInitialDate)
        .tint(Theme.gold)
    }

    private var monthNavigation: some View {
        HStack {
            monthButton(systemName: "chevron.left", accessibility: "Previous month") {
                changeMonth(by: -1)
            }

            Spacer(minLength: 12)

            Text(monthTitle)
                .font(Theme.serif(.title2, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 12)

            monthButton(systemName: "chevron.right", accessibility: "Next month") {
                changeMonth(by: 1)
            }
        }
        .padding(.horizontal, 2)
    }

    private func monthButton(systemName: String, accessibility: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.title3.weight(.medium))
                .foregroundStyle(Theme.inkSoft)
                .frame(width: 54, height: 54)
                .background(.white.opacity(0.78), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.9), lineWidth: 1))
                .shadow(color: .black.opacity(0.035), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibility)
    }

    private func dayButton(_ date: Date) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let hasCeremony = store.ceremonies.contains { calendar.isDate($0.date, inSameDayAs: date) }
        let day = calendar.component(.day, from: date)

        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                selectedDate = calendar.startOfDay(for: date)
            }
        } label: {
            VStack(spacing: 4) {
                Text("\(day)")
                    .font(.body.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.white : Theme.ink)
                    .frame(width: 44, height: 44)
                    .background {
                        if isSelected {
                            Circle().fill(Theme.gold)
                        }
                    }

                Circle()
                    .fill(Theme.gold)
                    .frame(width: 5, height: 5)
                    .opacity(hasCeremony ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
        .accessibilityValue(hasCeremony ? "Ceremonies scheduled" : "No ceremonies")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func ceremonyRow(_ ceremony: Ceremony) -> some View {
        Button {
            path.append(ceremony.id)
        } label: {
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Theme.gold)
                    .frame(width: 4)

                VStack(alignment: .leading, spacing: 7) {
                    Text(ceremony.displayTitle)
                        .font(Theme.serif(.title3, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)

                    Text("\(ceremony.timeText) · \(ceremony.venue.isEmpty ? "Venue to be confirmed" : ceremony.venue)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSoft)
                        .lineLimit(1)
                }
                .padding(.vertical, 18)
                .padding(.leading, 14)
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.ink.opacity(0.45))
                    .padding(.horizontal, 16)
            }
            .frame(minHeight: 84)
            .background(.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 16))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open \(ceremony.displayTitle), \(ceremony.timeText), \(ceremony.venue)")
        .accessibilityHint("Opens this ceremony")
    }

    private func selectInitialDate() {
        guard !hasInitialisedSelection else { return }
        hasInitialisedSelection = true
        let nextDate = store.upcomingCeremonies.first?.date ?? Date()
        selectedDate = calendar.startOfDay(for: nextDate)
        displayedMonth = calendar.startOfMonth(for: nextDate)
    }

    private func changeMonth(by amount: Int) {
        guard let newMonth = calendar.date(byAdding: .month, value: amount, to: displayedMonth),
              let monthRange = calendar.range(of: .day, in: .month, for: newMonth)
        else { return }

        let selectedDay = calendar.component(.day, from: selectedDate)
        let day = min(selectedDay, monthRange.count)
        guard let newSelection = calendar.date(byAdding: .day, value: day - 1, to: calendar.startOfMonth(for: newMonth))
        else { return }

        withAnimation(.easeInOut(duration: 0.2)) {
            displayedMonth = calendar.startOfMonth(for: newMonth)
            selectedDate = newSelection
        }
    }
}

private extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        let components = dateComponents([.year, .month], from: date)
        return self.date(from: components) ?? startOfDay(for: date)
    }
}
