//
//  OnTheDayCard.swift
//  Untitled20
//

import SwiftUI

// MARK: - On the day card

/// The logistics of the day itself, on the ceremony screen: where to go, when
/// to be there and who to call. The address opens Maps and the planner's
/// number opens Phone, so the officiant isn't typing an address at the kerb.
struct OnTheDayCard: View {
    let ceremony: Ceremony

    @Environment(\.openURL) private var openURL

    private var showsPlanner: Bool {
        !ceremony.trimmedPlannerName.isEmpty || !ceremony.trimmedPlannerPhone.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Label("On the day", systemImage: "mappin.and.ellipse")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.gold)

            VStack(alignment: .leading, spacing: 12) {
                if !ceremony.trimmedVenueAddress.isEmpty {
                    addressRow
                }
                if let arrival = ceremony.arrivalText {
                    arrivalRow(arrival)
                }
                if showsPlanner {
                    plannerRow
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    // MARK: - Address

    private var addressRow: some View {
        Button {
            if let url = mapsURL { openURL(url) }
        } label: {
            HStack(alignment: .top, spacing: 10) {
                rowIcon("mappin")

                VStack(alignment: .leading, spacing: 3) {
                    rowLabel("Address")
                    Text(ceremony.trimmedVenueAddress)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Image(systemName: "arrow.up.forward")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.gold)
                    .padding(.top, 3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Address, \(ceremony.trimmedVenueAddress)")
        .accessibilityHint("Opens Maps")
    }

    // MARK: - Arrival

    private func arrivalRow(_ arrival: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            rowIcon("clock")

            VStack(alignment: .leading, spacing: 3) {
                rowLabel("Arrive by")
                Text(arrival)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink)
            }

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Arrive by \(arrival)")
    }

    // MARK: - Planner

    private var plannerRow: some View {
        HStack(alignment: .top, spacing: 10) {
            rowIcon("person")

            VStack(alignment: .leading, spacing: 3) {
                rowLabel("Planner")

                if !ceremony.trimmedPlannerName.isEmpty {
                    Text(ceremony.trimmedPlannerName)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                }

                if !ceremony.trimmedPlannerPhone.isEmpty {
                    phoneButton
                }
            }

            Spacer(minLength: 0)
        }
    }

    private var phoneButton: some View {
        Button {
            if let url = phoneURL { openURL(url) }
        } label: {
            HStack(spacing: 5) {
                Text(ceremony.trimmedPlannerPhone)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                Image(systemName: "phone.fill")
                    .font(.caption2)
            }
            .foregroundStyle(Theme.gold)
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Call the planner on \(ceremony.trimmedPlannerPhone)")
        .accessibilityHint("Opens Phone")
    }

    // MARK: - Pieces

    private func rowIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.gold)
            .frame(width: 18)
            .padding(.top, 2)
    }

    private func rowLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(Theme.inkSoft)
    }

    // MARK: - Links

    private var mapsURL: URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "q", value: ceremony.trimmedVenueAddress)
        ]
        return components?.url
    }

    private var phoneURL: URL? {
        let dialable = ceremony.trimmedPlannerPhone.filter { $0.isNumber || $0 == "+" }
        guard !dialable.isEmpty else { return nil }
        return URL(string: "tel://\(dialable)")
    }
}
