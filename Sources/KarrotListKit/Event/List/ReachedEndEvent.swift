//
//  Copyright (c) 2024 Danggeun Market Inc.
//

import Foundation

/// An event that triggers when the user scrolls to the end of a list view.
public struct ReachedEndEvent: ListingViewEvent {

  /// Context for the `ReachedEndEvent`.
  public struct EventContext {}

  /// Defines the offset from the end of the list view that will trigger the event.
  public enum OffsetFromEnd {
    /// Triggers the event when the user scrolls within a multiple of the height of the content view.
    case relativeToContainerSize(multiplier: CGFloat)
    /// Triggers the event when the user scrolls within an absolute point value from the end.
    case absolute(CGFloat)
  }

  /// Defines how the visible container size is adjusted when calculating the trigger distance.
  public enum ContainerSizeAdjustment {

    /// Edges of `adjustedContentInset` to exclude from the visible container size.
    public struct Edges: OptionSet {

      public let rawValue: Int

      public init(rawValue: Int) {
        self.rawValue = rawValue
      }

      public static let top = Edges(rawValue: 1 << 0)
      public static let left = Edges(rawValue: 1 << 1)
      public static let bottom = Edges(rawValue: 1 << 2)
      public static let right = Edges(rawValue: 1 << 3)
      public static let all: Edges = [.top, .left, .bottom, .right]
    }

    /// Uses the collection view bounds without adjustment.
    case none
    /// Excludes the selected `adjustedContentInset` edges from the visible container size.
    case adjustedContentInset(edges: Edges)
  }

  /// The offset from the end of the list view that will trigger the event.
  let offset: OffsetFromEnd
  /// The adjustment applied to the visible container size.
  let containerSizeAdjustment: ContainerSizeAdjustment
  /// The handler that will be called when the event is triggered.
  let handler: (EventContext) -> Void
}
