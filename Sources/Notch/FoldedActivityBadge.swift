import SwiftUI

// MARK: - Model

extension NotchViewModel {
    /// One provider shown on the folded notch: whose agent is working, or
    /// waiting on you.
    struct FoldedActivityItem: Identifiable, Equatable {
        let id: String
        let glyph: ProviderGlyph
        let customIconFilename: String?
        /// Waiting on you rather than merely busy — drawn in the watch colour,
        /// as the ring's own activity colour does.
        let waiting: Bool
    }

    /// **Where the folded badge is drawn**, in stack space: `lead` and
    /// `length` along the edge, `across` and `depth` inward from the bezel.
    ///
    /// `tuck` is how much of the badge's length sits inside the display's own
    /// hole, at the end that meets it — black on black there, so the badge
    /// reads as the hardware notch widening rather than a second object beside
    /// it. Zero away from the hole. `tuckAtLead` says which end that is.
    struct FoldedBadgeFrame: Equatable {
        var lead: CGFloat
        var length: CGFloat
        var across: CGFloat
        var depth: CGFloat
        var tuck: CGFloat = 0
        var tuckAtLead: Bool = false
        /// What the glyphs and their spacing are scaled by. The size setting,
        /// except beside the hole: joined, the notch's own scale is set by the
        /// hardware and drawn far smaller, and the badge is only as deep as the
        /// hole, so its glyphs are sized in plain points.
        var contentScale: CGFloat = 1
    }

    /// No more glyphs than this: past four the badge stops being a glance.
    static let foldedActivityLimit = 4

    /// Design sizes of the badge, in points before the size setting.
    enum FoldedBadgeMetrics {
        static let glyph: CGFloat = 14
        static let spacing: CGFloat = 6
        static let padding: CGFloat = 9
        static let depth: CGFloat = 24
        /// How far the badge reaches into the display's hole when joined to it.
        static let tuck: CGFloat = 10
    }

    /// **The providers to show on the folded notch** — empty unless the
    /// setting is on and the notch is folded.
    ///
    /// Working or waiting only: a finished or idle session is not "in use".
    /// One entry per provider, since every account of a provider shares its
    /// sessions and would otherwise repeat the same glyph; local models are
    /// their own cells and keep their own entries.
    var foldedActivity: [FoldedActivityItem] {
        guard showsActiveAgentWhenFolded, !isExpanded, carry == nil else { return [] }
        var seen = Set<String>()
        var items: [FoldedActivityItem] = []
        for snapshot in snapshots {
            guard let activity = activity(for: snapshot),
                  activity.state == .working || activity.state == .waiting else { continue }
            let key = snapshot.localModel == nil ? snapshot.providerID : snapshot.id
            guard seen.insert(key).inserted else { continue }
            items.append(FoldedActivityItem(id: key, glyph: snapshot.glyph,
                                            customIconFilename: snapshot.customIconFilename,
                                            waiting: activity.state == .waiting))
            if items.count == Self.foldedActivityLimit { break }
        }
        return items
    }

    /// The badge for `count` glyphs: over the folded pill and deeper than it,
    /// or — folded into the display's hole, where there is no pill — beside
    /// the hole, on the side the readings are carried.
    func foldedBadgeFrame(count: Int) -> FoldedBadgeFrame? {
        guard count > 0 else { return nil }
        typealias M = FoldedBadgeMetrics
        func content(_ scale: CGFloat) -> CGFloat {
            (CGFloat(count) * M.glyph + CGFloat(count - 1) * M.spacing + 2 * M.padding) * scale
        }

        if mergesWithCutout, let cutout {
            let content = content(1)
            let middle = (cutoutSpan(cellCount: snapshots.count) + 2 * slack) / 2
            let half = cutout.width / 2
            let left = carriedOnTheLeft
            return FoldedBadgeFrame(
                lead: left ? middle - half - content : middle + half - M.tuck,
                length: content + M.tuck,
                across: 0,
                depth: cutout.depth,
                tuck: M.tuck,
                tuckAtLead: !left,
                contentScale: 1
            )
        }

        let scale = sizeScale
        let bar = cellWing
        let length = max(bar.length, content(scale))
        return FoldedBadgeFrame(lead: bar.lead + bar.length / 2 - length / 2,
                                length: length,
                                across: edgeGap,
                                depth: M.depth * scale,
                                contentScale: scale)
    }
}

// MARK: - View

/// **Which agent is in use, with the notch folded.** A black pill at the edge
/// carrying the glyph of each provider whose agent is working or waiting.
///
/// Static on purpose: a SwiftUI `repeatForever` re-lays out the whole notch
/// every frame (see `BusyWaveView`), and a glyph that is there only while an
/// agent works already says it is working.
struct FoldedActivityBadge: View {
    let items: [NotchViewModel.FoldedActivityItem]
    let badge: NotchViewModel.FoldedBadgeFrame
    let edge: NotchEdge
    let place: NotchPlacement
    /// The floating slab has no bezel to be flush with, so every corner rounds.
    let floats: Bool

    private typealias M = NotchViewModel.FoldedBadgeMetrics

    var body: some View {
        let rect = place.rect(along: badge.lead, across: badge.across,
                              length: badge.length, depth: badge.depth)
        let scale = badge.contentScale
        let radius = min(badge.depth / 2, 10 * scale)
        ZStack {
            UnevenRoundedRectangle(cornerRadii: Self.radii(edge: edge, radius: radius, all: floats))
                .fill(Palette.notch)
            glyphs(size: M.glyph * scale, spacing: M.spacing * scale)
                .padding(tuckEdge, badge.tuck)
        }
        .frame(width: rect.width, height: rect.height)
        .position(x: rect.midX, y: rect.midY)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func glyphs(size: CGFloat, spacing: CGFloat) -> some View {
        let marks = ForEach(items) { item in
            ProviderGlyphView(glyph: item.glyph, customIconFilename: item.customIconFilename,
                              size: size)
                .foregroundStyle(item.waiting ? Palette.watch : Palette.textPrimary)
        }
        if edge.isVertical {
            VStack(spacing: spacing) { marks }
        } else {
            HStack(spacing: spacing) { marks }
        }
    }

    /// The end of the badge inside the hole, kept clear of glyphs.
    private var tuckEdge: Edge.Set {
        switch (edge.isVertical, badge.tuckAtLead) {
        case (false, true): return .leading
        case (false, false): return .trailing
        case (true, true): return .top
        case (true, false): return .bottom
        }
    }

    /// The corners away from the bezel round; the two against it stay square,
    /// so the badge comes out of the screen's edge as the notch does.
    static func radii(edge: NotchEdge, radius r: CGFloat, all: Bool) -> RectangleCornerRadii {
        if all { return RectangleCornerRadii(topLeading: r, bottomLeading: r,
                                             bottomTrailing: r, topTrailing: r) }
        switch edge {
        case .top:    return RectangleCornerRadii(bottomLeading: r, bottomTrailing: r)
        case .bottom: return RectangleCornerRadii(topLeading: r, topTrailing: r)
        case .left:   return RectangleCornerRadii(bottomTrailing: r, topTrailing: r)
        case .right:  return RectangleCornerRadii(topLeading: r, bottomLeading: r)
        }
    }
}
