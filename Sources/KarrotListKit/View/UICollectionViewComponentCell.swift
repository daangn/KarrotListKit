//
//  Copyright (c) 2024 Danggeun Market Inc.
//

import Combine

#if canImport(UIKit)
import UIKit

public final class UICollectionViewComponentCell: UICollectionViewCell, ComponentRenderable {

  public internal(set) var renderedContent: UIView?

  var coordinator: Any?

  var renderedComponent: AnyComponent?

  /// The `didEndDisplaying` event captured when the cell was configured.
  ///
  /// UIKit passes the pre-removal index path to `didEndDisplaying`, and the adapter's
  /// list has already been replaced with the new one by the time the callback fires.
  /// Resolving the event by index path can therefore invoke the wrong item's handler
  /// (index shift) or none at all (removed item). The adapter stores the event here
  /// at configuration time and fires it without looking up the list.
  var didEndDisplayingEvent: DidEndDisplayingEvent?

  var cancellables: [AnyCancellable]?

  var onSizeChanged: ((CGSize) -> Void)?

  private var previousBounds: CGSize = .zero

  // MARK: - Initializing

  @available(*, unavailable)
  required init?(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override init(frame: CGRect) {
    super.init(frame: frame)

    backgroundColor = .clear
    contentView.backgroundColor = .clear
  }

  deinit {
    cancellables?.forEach { $0.cancel() }
  }

  // MARK: - Override Methods

  public override func traitCollectionDidChange(
    _ previousTraitCollection: UITraitCollection?
  ) {
    super.traitCollectionDidChange(previousTraitCollection)

    if shouldInvalidateContentSize(
      previousTraitCollection: previousTraitCollection
    ) {
      previousBounds = .zero
    }
  }

  public override func prepareForReuse() {
    super.prepareForReuse()

    previousBounds = .zero
    cancellables?.forEach { $0.cancel() }
    // Normally cleared when `didEndDisplaying` fires; released here too in case it doesn't.
    didEndDisplayingEvent = nil
  }

  public override func layoutSubviews() {
    super.layoutSubviews()

    previousBounds = bounds.size
  }

  public override func preferredLayoutAttributesFitting(
    _ layoutAttributes: UICollectionViewLayoutAttributes
  ) -> UICollectionViewLayoutAttributes {
    let attributes = super.preferredLayoutAttributesFitting(layoutAttributes)

    guard let renderedContent else {
      return attributes
    }

    if KarrotListKitFeatureFlag.provider.isEnabled(for: .usesCachedViewSize),
       previousBounds == attributes.size {
      return attributes
    }

    let size = renderedContent.sizeThatFits(contentView.bounds.size)

    if renderedComponent != nil {
      onSizeChanged?(size)
    }

    attributes.frame.size = size

    return attributes
  }
}
#endif
