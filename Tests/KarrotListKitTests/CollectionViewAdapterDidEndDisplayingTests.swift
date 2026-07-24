//
//  Copyright (c) 2026 Danggeun Market Inc.
//

#if canImport(UIKit)
import UIKit
import XCTest

@testable import KarrotListKit

/// Regression tests for `didEndDisplaying` dispatch during list updates.
///
/// UIKit passes the pre-removal index path to `didEndDisplaying`, and the adapter's
/// list has already been replaced with the new one by the time the callback fires.
/// These tests drive a real `UICollectionView` through batch updates to verify that
/// the events of removed items are fired with the correct component identity.
final class CollectionViewAdapterDidEndDisplayingTests: XCTestCase {

  final class FixedHeightContentView: UIView {
    override func sizeThatFits(_ size: CGSize) -> CGSize {
      CGSize(width: size.width, height: 44.0)
    }
  }

  struct IdentifiableComponent: Component {

    struct ViewModel: Equatable {
      let id: String
    }

    typealias Content = FixedHeightContentView
    typealias Coordinator = Void

    var layoutMode: ContentLayoutMode {
      .flexibleHeight(estimatedHeight: 44.0)
    }

    let viewModel: ViewModel

    init(id: String) {
      self.viewModel = ViewModel(id: id)
    }

    func renderContent(coordinator: Coordinator) -> FixedHeightContentView {
      FixedHeightContentView()
    }

    func render(in content: FixedHeightContentView, coordinator: Coordinator) {
      // nothing
    }
  }

  final class EventRecorder {

    struct Event {
      let ownerID: String
      let indexPath: IndexPath
      let componentID: String?
    }

    var events: [Event] = []
  }

  /// Enables `usesStoredDidEndDisplayingEvent` so these tests exercise the stored-event path.
  struct FlagProvider: FeatureFlagProviding {
    func featureFlags() -> [FeatureFlagItem] {
      [.init(type: .usesStoredDidEndDisplayingEvent, isEnabled: true)]
    }
  }

  var window: UIWindow!

  override func setUp() {
    super.setUp()

    KarrotListKitFeatureFlag.provider = FlagProvider()
  }

  override func tearDown() {
    KarrotListKitFeatureFlag.provider = DefaultFeatureFlagProvider()
    window?.isHidden = true
    window = nil

    super.tearDown()
  }

  func sut() -> (UICollectionView, CollectionViewAdapter) {
    let layoutAdapter = CollectionViewLayoutAdapter()
    let collectionView = UICollectionView(layoutAdapter: layoutAdapter)
    let adapter = CollectionViewAdapter(
      configuration: .init(),
      collectionView: collectionView,
      layoutAdapter: layoutAdapter,
      prefetchingPlugins: []
    )
    window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390.0, height: 844.0))
    collectionView.frame = window.bounds
    window.addSubview(collectionView)
    window.makeKeyAndVisible()
    return (collectionView, adapter)
  }

  func list(ids: [String], recorder: EventRecorder) -> List {
    List {
      Section(
        id: "section",
        cells: ids.map { id in
          Cell(id: id, component: IdentifiableComponent(id: id))
            .didEndDisplay { context in
              recorder.events.append(
                .init(
                  ownerID: id,
                  indexPath: context.indexPath,
                  componentID: (context.anyComponent.base as? IdentifiableComponent)?.viewModel.id
                )
              )
            }
        }
      )
      .withSectionLayout(.vertical)
    }
  }

  func applyAndWait(
    _ adapter: CollectionViewAdapter,
    _ list: List,
    _ collectionView: UICollectionView
  ) {
    let expectation = expectation(description: "apply")
    adapter.apply(list, updateStrategy: .nonanimatedBatchUpdates) {
      expectation.fulfill()
    }
    wait(for: [expectation], timeout: 1.0)
    window.layoutIfNeeded()
    collectionView.layoutIfNeeded()
  }

  /// The first layout pass that materializes cells can require a run-loop turn,
  /// so spin the main run loop until the cells become visible.
  func waitForVisibleCells(
    _ collectionView: UICollectionView,
    count: Int,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    let deadline = Date().addingTimeInterval(1.0)
    while collectionView.visibleCells.count < count, Date() < deadline {
      RunLoop.current.run(until: Date().addingTimeInterval(0.01))
      collectionView.layoutIfNeeded()
    }
    XCTAssertEqual(collectionView.visibleCells.count, count, file: file, line: line)
  }
}

// MARK: - Item removal

extension CollectionViewAdapterDidEndDisplayingTests {

  func test_given_visibleCells_when_applyRemovesFirstItem_then_removedItemEventFiresWithItsComponent() {
    // given
    let recorder = EventRecorder()
    let (collectionView, adapter) = sut()
    applyAndWait(adapter, list(ids: ["A", "B"], recorder: recorder), collectionView)
    waitForVisibleCells(collectionView, count: 2)

    // when: "B" shifts from item 1 to item 0
    applyAndWait(adapter, list(ids: ["B"], recorder: recorder), collectionView)

    // then: the removed item's event fires, and every fired event carries the
    // component of its own item — never a neighbor's. (Surviving cells may also
    // legitimately end display when the update replaces their cell instances.)
    XCTAssertTrue(recorder.events.contains { $0.ownerID == "A" })
    for event in recorder.events {
      XCTAssertEqual(event.componentID, event.ownerID)
    }
  }

  func test_given_visibleCells_when_applyRemovesLastItem_then_removedItemEventFires() {
    // given
    let recorder = EventRecorder()
    let (collectionView, adapter) = sut()
    applyAndWait(adapter, list(ids: ["A", "B"], recorder: recorder), collectionView)
    waitForVisibleCells(collectionView, count: 2)

    // when: the pre-removal index path (item 1) is out of bounds in the new list
    applyAndWait(adapter, list(ids: ["A"], recorder: recorder), collectionView)

    // then: the removed item's event fires even though its index path no longer
    // resolves in the new list, and every fired event carries its own component
    XCTAssertTrue(recorder.events.contains { $0.ownerID == "B" })
    for event in recorder.events {
      XCTAssertEqual(event.componentID, event.ownerID)
    }
  }

  func test_given_renderedCell_when_didEndDisplayingTwice_then_eventFiresOnce() throws {
    // given
    let recorder = EventRecorder()
    let (collectionView, adapter) = sut()
    applyAndWait(adapter, list(ids: ["A"], recorder: recorder), collectionView)
    waitForVisibleCells(collectionView, count: 1)
    let indexPath = IndexPath(item: 0, section: 0)
    let cell = try XCTUnwrap(collectionView.cellForItem(at: indexPath))

    // when
    collectionView.delegate?.collectionView?(
      collectionView,
      didEndDisplaying: cell,
      forItemAt: indexPath
    )
    collectionView.delegate?.collectionView?(
      collectionView,
      didEndDisplaying: cell,
      forItemAt: indexPath
    )

    // then: the event fires once per display cycle
    XCTAssertEqual(recorder.events.count, 1)
  }
}

// MARK: - Reuse safety net

extension CollectionViewAdapterDidEndDisplayingTests {

  func test_given_renderedCell_when_prepareForReuseBeforeDidEndDisplaying_then_eventDoesNotFire() throws {
    // given
    let recorder = EventRecorder()
    let (collectionView, adapter) = sut()
    applyAndWait(adapter, list(ids: ["A"], recorder: recorder), collectionView)
    waitForVisibleCells(collectionView, count: 1)
    let indexPath = IndexPath(item: 0, section: 0)
    let cell = try XCTUnwrap(collectionView.cellForItem(at: indexPath))

    // when: the cell is recycled without a paired didEndDisplaying, then a stray
    // didEndDisplaying arrives for the now-reused cell
    cell.prepareForReuse()
    collectionView.delegate?.collectionView?(
      collectionView,
      didEndDisplaying: cell,
      forItemAt: indexPath
    )

    // then: prepareForReuse cleared the stored event, so no stale handler fires
    XCTAssertTrue(recorder.events.isEmpty)
  }
}
#endif
