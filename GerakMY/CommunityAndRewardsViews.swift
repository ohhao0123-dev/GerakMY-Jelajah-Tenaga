import SwiftUI

struct CommunityView: View {
    @Bindable var model: AppModel
    @State private var selectedEvent: MovementEvent?
    @State private var showingHostForm = false

    private let events: [MovementEvent] = [
        .init(id: "klcc-squat", title: "Sunrise Squat Circle", venue: "KLCC Park", distance: "1.2 km", dateLabel: "Sun · 7:30 AM", participants: 8, capacity: 12, systemImage: "sunrise.fill"),
        .init(id: "titiwangsa", title: "Merdeka Movement Mix", venue: "Titiwangsa Lake", distance: "3.8 km", dateLabel: "Sat · 5:00 PM", participants: 14, capacity: 20, systemImage: "figure.run"),
        .init(id: "pj-chair", title: "Beginner Chair Squats", venue: "Taman Jaya", distance: "7.1 km", dateLabel: "Wed · 6:30 PM", participants: 5, capacity: 10, systemImage: "chair.lounge.fill")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                communityHero
                HStack {
                    Text("Nearby movement events").font(.title2.bold())
                    Spacer()
                    Button("Host") { showingHostForm = true }.font(.subheadline.bold()).foregroundStyle(GerakTheme.gold)
                }
                ForEach(events) { event in
                    Button { selectedEvent = event } label: { eventCard(event) }
                        .buttonStyle(.plain)
                }
                friendSection
                promoCard
                Text("Nearby distances and people are demo data. A production release asks for approximate location only after you opt in.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(16)
        }
        .background(GerakTheme.ink)
        .foregroundStyle(.white)
        .navigationTitle("Gerak together")
        .sheet(item: $selectedEvent) { event in
            EventDetailSheet(model: model, event: event)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showingHostForm) { HostEventSheet() }
    }

    private var communityHero: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("COMMUNITY").font(.caption.weight(.black)).tracking(1).foregroundStyle(GerakTheme.hibiscus)
            Text("Movement is easier together.").font(.largeTitle.bold())
            Text("Join a public session, bring a friend, or host a safe group challenge near you.").foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func eventCard(_ event: MovementEvent) -> some View {
        HStack(spacing: 13) {
            Image(systemName: event.systemImage).font(.title2).foregroundStyle(GerakTheme.ink)
                .frame(width: 48, height: 48).background(GerakTheme.gold).clipShape(RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 3) {
                Text(event.title).font(.headline)
                Text("\(event.dateLabel) · \(event.venue)").font(.caption).foregroundStyle(.secondary)
                Text("\(event.participants)/\(event.capacity) going · \(event.distance)").font(.caption2).foregroundStyle(GerakTheme.forest)
            }
            Spacer()
            Image(systemName: model.joinedEventIDs.contains(event.id) ? "checkmark.circle.fill" : "chevron.right")
                .foregroundStyle(model.joinedEventIDs.contains(event.id) ? GerakTheme.forest : .secondary)
        }
        .gerakPanel()
    }

    private var friendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Friends moving nearby").font(.title2.bold())
            HStack(spacing: 12) {
                FriendChip(initials: "AY", name: "Aisyah", detail: "2 km · 6 day streak")
                FriendChip(initials: "RK", name: "Raj", detail: "4 km · Free Sat")
            }
        }
    }

    private var promoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Invite a movement buddy", systemImage: "megaphone.fill").font(.headline)
            Text("Your friend receives a trial mission. You both earn 15 Wau tokens after their first verified workout.").font(.subheadline).foregroundStyle(.secondary)
            ShareLink(item: URL(string: "https://gerakmy-movement.clairechong998.chatgpt.site/?ref=GERAKMY15")!, subject: Text("Join my GerakMY mission"), message: Text("Move with me on GerakMY: Jelajah Tenaga.")) {
                Label("Share promo link", systemImage: "square.and.arrow.up").font(.headline)
            }
            .foregroundStyle(GerakTheme.hibiscus)
        }
        .gerakPanel()
    }
}

private struct FriendChip: View {
    let initials: String
    let name: String
    let detail: String
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(initials).font(.headline).foregroundStyle(.white).frame(width: 42, height: 42).background(GerakTheme.hibiscus).clipShape(Circle())
            Text(name).font(.headline)
            Text(detail).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .gerakPanel()
    }
}

private struct EventDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var model: AppModel
    let event: MovementEvent
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: event.systemImage).font(.system(size: 42)).foregroundStyle(GerakTheme.gold)
            Text(event.title).font(.largeTitle.bold())
            Label(event.dateLabel, systemImage: "calendar")
            Label("\(event.venue) · \(event.distance)", systemImage: "mappin.and.ellipse")
            Label("Public group · \(event.participants)/\(event.capacity) participants", systemImage: "person.3")
            Spacer()
            Button(model.joinedEventIDs.contains(event.id) ? "Leave event" : "Join as participant") {
                model.toggleEvent(event); dismiss()
            }
            .buttonStyle(GerakPrimaryButtonStyle())
        }
        .padding(20)
        .background(GerakTheme.paper)
        .foregroundStyle(GerakTheme.ink)
    }
}

private struct HostEventSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = "Community Squat Circle"
    @State private var venue = "Public park"
    var body: some View {
        NavigationStack {
            Form {
                Section("EVENT") { TextField("Title", text: $title); TextField("Public venue", text: $venue) }
                Section("SAFETY") { Label("Public locations only", systemImage: "person.3.fill"); Label("Host contact is hidden until joining", systemImage: "lock.shield") }
                Section { Text("Prototype: hosting creates a local preview only. Production events require moderation and reporting tools.").font(.caption).foregroundStyle(.secondary) }
            }
            .navigationTitle("Host an event")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Save draft") { dismiss() } } }
        }
    }
}

struct RewardRoomView: View {
    @Bindable var model: AppModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    VStack(alignment: .leading) { Text("RAKAN GERAK").font(.caption.weight(.black)).foregroundStyle(GerakTheme.hibiscus); Text("Fitting room").font(.largeTitle.bold()) }
                    Spacer()
                    Label("\(model.wauTokens)", systemImage: "moon.stars.fill").font(.headline).padding(10).background(GerakTheme.gold).foregroundStyle(GerakTheme.ink).clipShape(RoundedRectangle(cornerRadius: 9))
                }
                AvatarView(outfitID: model.equippedOutfitID).frame(height: 220).gerakPanel()
                Text("Outfits").font(.title2.bold())
                ForEach(OutfitItem.catalogue) { item in
                    Button { model.purchaseOrEquip(item) } label: {
                        HStack {
                            Image(systemName: item.systemImage).frame(width: 34).foregroundStyle(GerakTheme.hibiscus)
                            VStack(alignment: .leading) { Text(item.name).font(.headline); Text(model.ownedOutfitIDs.contains(item.id) ? (model.equippedOutfitID == item.id ? "Equipped" : "Owned · tap to equip") : "\(item.price) Wau tokens").font(.caption).foregroundStyle(.secondary) }
                            Spacer(); Image(systemName: model.equippedOutfitID == item.id ? "checkmark.circle.fill" : "chevron.right")
                        }.gerakPanel()
                    }.buttonStyle(.plain)
                }
                Text("LencanaMY").font(.title2.bold())
                LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 12) {
                    ForEach(RewardBadge.catalogue) { badge in BadgeTile(badge: badge, unlocked: model.earnedBadgeIDs.contains(badge.id)) }
                }
            }.padding(16)
        }.background(GerakTheme.ink).foregroundStyle(.white).navigationTitle("Rewards")
    }
}

private struct AvatarView: View {
    let outfitID: String
    var body: some View {
        ZStack {
            Circle().fill(GerakTheme.gold.opacity(0.25)).frame(width: 180)
            Image(systemName: "figure.stand").font(.system(size: 140, weight: .bold)).foregroundStyle(GerakTheme.ink)
            Image(systemName: OutfitItem.catalogue.first(where: { $0.id == outfitID })?.systemImage ?? "tshirt.fill").font(.system(size: 55)).foregroundStyle(GerakTheme.hibiscus).offset(y: -8)
        }
    }
}

private struct BadgeTile: View {
    let badge: RewardBadge
    let unlocked: Bool
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: unlocked ? badge.systemImage : "lock.fill").font(.title).foregroundStyle(unlocked ? GerakTheme.gold : .secondary).frame(width: 64, height: 64).background(unlocked ? GerakTheme.forest : GerakTheme.muted.opacity(0.25)).clipShape(Circle())
            Text(badge.name).font(.subheadline.bold()).multilineTextAlignment(.center)
            Text(badge.subtitle).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(12).background(GerakTheme.cream).foregroundStyle(GerakTheme.ink).clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
