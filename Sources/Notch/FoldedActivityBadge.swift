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
    /// `inset` is how much of the badge's depth, from the bezel, is hidden
    /// inside the display's own hole — black on black there, so the badge reads
    /// as the hardware notch growing downward, as the iPhone's island does,
    /// with the glyphs on the part below it. Zero away from the hole.
    struct FoldedBadgeFrame: Equatable {
        var lead: CGFloat
        var length: CGFloat
        var across: CGFloat
        var depth: CGFloat
        var inset: CGFloat = 0
        /// What the glyphs and their spacing are scaled by. The size setting,
        /// except at the hole: joined, the notch's own scale is set by the
        /// hardware and drawn far smaller, so its glyphs are sized in plain
        /// points.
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
    /// or — folded into the display's hole, where there is no pill — hanging
    /// below the hole, as wide as it, like the iPhone's island. Beside the hole
    /// it would cover the menus of the app in front.
    func foldedBadgeFrame(count: Int) -> FoldedBadgeFrame? {
        guard count > 0 else { return nil }
        typealias M = FoldedBadgeMetrics
        func content(_ scale: CGFloat) -> CGFloat {
            (CGFloat(count) * M.glyph + CGFloat(count - 1) * M.spacing + 2 * M.padding) * scale
        }

        if mergesWithCutout, let cutout {
            let length = max(cutout.width, content(1))
            let middle = (cutoutSpan(cellCount: snapshots.count) + 2 * slack) / 2
            return FoldedBadgeFrame(lead: middle - length / 2,
                                    length: length,
                                    across: 0,
                                    depth: cutout.depth + M.depth,
                                    inset: cutout.depth,
                                    contentScale: 1)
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
        let radius = min((badge.depth - badge.inset) / 2, 12 * scale)
        ZStack {
            UnevenRoundedRectangle(cornerRadii: Self.radii(edge: edge, radius: radius, all: floats))
                .fill(Palette.notch)
            glyphs(size: M.glyph * scale, spacing: M.spacing * scale)
                .padding(bezelEdge, badge.inset)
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

    /// The side against the bezel, where the part inside the hole is.
    private var bezelEdge: Edge.Set {
        switch edge {
        case .top:    return .top
        case .bottom: return .bottom
        case .left:   return .leading
        case .right:  return .trailing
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
