//
//  ViewController.swift
//  VideoPlayer
//
//  Created by Rakesh on 19/08/2019.
//  Copyright © 2019 Sans Pareil Technologies. All rights reserved.
//
// http://www.rockhoppertech.com/blog/swift-nstableview-and-nsarraycontroller/
// https://stackoverflow.com/questions/28281045/view-based-nstableview-editing
// https://github.com/awojnowski/SwiftVideoPlayer/blob/master/src/VideoPlayer.swift

import Cocoa
import AVKit
import AVFoundation
import os

class ViewController: NSViewController
{
  deinit
  {
    removeObservers()
  }

  override func viewDidLoad()
  {
    super.viewDidLoad()
    tableView.sizeLastColumnToFit()
  }

  override func viewDidAppear() {
    super.viewDidAppear()
    self.view.window?.title = self.title ?? "Video Player"
    createRecentMenu()
  }

  override var representedObject: Any?{
    didSet {
    // Update the view, if already loaded.
    }
  }

  @IBOutlet weak var tabView: NSTabView!
  @IBOutlet weak var tableView: NSTableView!
  @IBOutlet weak var label: NSTextField!
  @IBOutlet weak var playerView: AVPlayerView!
  @IBOutlet weak var arrayController: NSArrayController!
  @objc dynamic var files = [File]()

  private var path : String?
  private let defaults = UserDefaults()
  private let playingFileKey = "currentFile"
  private let playingIndexKey = "currentIndex"
  private var currentIndex = 0
  private let recentKey = "recentDirectories"
  private let logger = OSLog(subsystem: "com.sptci.VideoPlayer.plist", category: "controller")

  @objc func openDocument(sender: Any?)
  {
    if let menuItem = sender as? NSMenuItem
    {
      openDirectory(directory: menuItem.title)
    }
    else
    {
      os_log(.error, log: logger, "Invalid sender %@", String(describing: sender))
    }
  }

  func openDirectory(directory: String)
  {
    closeFile()
    if directory.last == "/"
    {
      var copy = directory
      copy.removeLast()
      self.path = copy
    }
    else
    {
      self.path = directory
    }

    saveRecent(path: directory)
    createRecentMenu()
    self.view.window?.title = "Video Player : \(directory)"

    let lastPlayed = LastPlayed(path: storedFile(), index: storedIndex())
    Task.detached { await self.listFiles(path: directory, lastPlayed: lastPlayed) }
  }

  func closeFile(sender: Any? = nil)
  {
    if let _ = path
    {
      playerView.player?.replaceCurrentItem(with: nil)
      removeObservers()
      let indexSet = IndexSet(integersIn: files.indices)
      arrayController.remove(atArrangedObjectIndexes: indexSet)
      files.removeAll()
    }
    path = nil
    tabView.selectTabViewItem(at: 0)
    label.stringValue = ""
  }

  @IBAction func doubleClick(sender: Any)
  {
    let row = tableView.selectedRow
    if row < 0 { return }
    playFile(row: row)
  }

  func playOrPause(sender: Any? = nil)
  {
    let pm = NSApplication.shared.mainMenu?.item(at: 2)
    os_log(.debug, log: logger, "Menu item %@", String(describing: pm?.title))
    let ppm = pm?.submenu?.item(at: 0)
    os_log(.debug, log: logger, "Sub menu %@", String(describing: ppm?.title))

    if let player = playerView.player
    {
      if player.rate > 0
      {
        player.pause()
        ppm?.title = "Play"
        os_log("Pausing player", log: logger, type: .debug)
      }
      else
      {
        player.play()
        ppm?.title = "Pause"
        os_log("Playing player", log: logger, type: .debug)
      }
    }
  }

  func playPrevious(sender: Any? = nil)
  {
    currentIndex -= 1
    if currentIndex < 0  { currentIndex = files.count - 1 }

    playFile(row: currentIndex)
  }

  func playNext(sender: Any? = nil)
  {
    currentIndex += 1
    if currentIndex == files.count  { currentIndex = 0 }

    playFile(row: currentIndex)
  }

  func showInFinder(sender: Any?)
  {
    if files.isEmpty { return }
    let file = files[currentIndex]
    //NSWorkspace.shared.activateFileViewerSelecting([file.url])
    NSWorkspace.shared.selectFile(file.path, inFileViewerRootedAtPath: "")
  }

  func copyFileName(sender: Any?)
  {
    if files.isEmpty { return }
    let file = files[currentIndex]
    let pasteboard = NSPasteboard.general
    pasteboard.declareTypes([NSPasteboard.PasteboardType.string], owner: nil)
    pasteboard.setString(file.path, forType: NSPasteboard.PasteboardType.string)
  }

  func deleteFile(sender: Any?)
  {
    func confirmed() -> Bool
    {
      let alert = NSAlert()
      alert.messageText = "Delete File?"
      alert.informativeText = "Are you sure you wish to delete file permanently?"
      alert.alertStyle = .warning
      alert.addButton(withTitle: "No")
      alert.addButton(withTitle: "Yes")
      return alert.runModal() == .alertSecondButtonReturn
    }

    if files.isEmpty { return }
    let file = files[currentIndex]
    if confirmed()
    {
      let fm = FileManager.default
      if fm.isDeletableFile(atPath: file.path)
      {
        os_log(.info, log: logger, "User wants to delete file %@ at index: %d", file.path, currentIndex)
        do
        {
          try fm.removeItem(at: file.url)
          arrayController.removeObject(file)

          if currentIndex < files.count
          {
            currentIndex -= 1
            playNext()
          }
          else
          {
            currentIndex = -1
            playNext()
          }
        }
        catch { os_log(.error, log: logger, "Unable to delete file %@", file.path) }
      }
    }
    else
    {
      os_log(.info, log: logger, "User cancelled delete for file %@", file.path)
    }
  }

  override func observeValue(forKeyPath keyPath: String?,
      of object: Any?, change: [NSKeyValueChangeKey : Any]?,
      context: UnsafeMutableRawPointer?)
  {
    let obj = object as? NSObject
    if obj != self.playerView.player?.currentItem
    {
      super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
      return
    }

    os_log("Notification from player", log: logger, type: .debug)
    if keyPath != "status"
    {
      super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
      return
    }

    let status : AVPlayerItem.Status? = self.playerView.player?.currentItem?.status
    if status == AVPlayerItem.Status.failed || status == AVPlayerItem.Status.unknown { playNext() }
  }

  @objc func playerFailed(notification: NSNotification)
  {
    os_log(.error, log: logger, "Error playing file: %@", files[currentIndex].path)
    playNext()
  }
  
  @objc func playerPlayedToEnd(notification: NSNotification)
  {
    os_log(.debug, log: logger, "Received end notification for %@", files[currentIndex].path)
    playNext()
  }

  private func addObservers()
  {
    self.playerView.player?.currentItem?.addObserver(self, forKeyPath: "status", options: [], context: nil)

    NotificationCenter.default.addObserver(self, selector: #selector(ViewController.playerFailed(notification:)), name: AVPlayerItem.failedToPlayToEndTimeNotification, object: self.playerView.player?.currentItem)
    NotificationCenter.default.addObserver(self, selector: #selector(ViewController.playerPlayedToEnd(notification:)), name: AVPlayerItem.didPlayToEndTimeNotification, object: self.playerView.player?.currentItem)
  }

  private func removeObservers()
  {
    self.playerView.player?.currentItem?.removeObserver(self, forKeyPath: "status")
    NotificationCenter.default.removeObserver(self)
  }

  private func playFile(row: Int)
  {
    if !FileManager.default.fileExists(atPath: self.path!)
    {
      let alert = NSAlert()
      alert.messageText = "Directory unavailable!"
      alert.informativeText = "Root directory not longer available.  Remount..."
      alert.alertStyle = .critical
      alert.addButton(withTitle: "OK")
      alert.beginSheetModal(for: self.view.window!) { (returnCode: NSApplication.ModalResponse) -> Void in
        self.playFileInternal(row: row)
      }
    }
    else
    {
      playFileInternal(row: row)
    }
  }

  private func playFileInternal(row: Int)
  {
    removeObservers()
    currentIndex = row
    tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)

    let file = files[row]
    if let player = playerView.player
    {
      let asset = AVURLAsset(url: file.url)
      let item = AVPlayerItem(asset: asset)
      player.replaceCurrentItem(with: item)
    }
    else
    {
      let player = AVPlayer(url: file.url)
      player.actionAtItemEnd = AVPlayer.ActionAtItemEnd.none
      player.preventsDisplaySleepDuringVideoPlayback = true
      player.volume = 0.0
      playerView.player = player
    }

    addObservers()
    playerView.player?.play()
    tabView.selectTabViewItem(at: 1)
    tableView.scrollRowToVisible(row)
    label.stringValue = "\(file.path) (\(currentIndex)/\(files.count))"
    setPlaying(file: file)
    setPlayingIndex(row: row)
  }

  nonisolated private func listFiles(path: String, lastPlayed: LastPlayed) async
  {
    guard let url = URL(string: "file://localhost\(path)") else {
      os_log(.error, log: logger, "Unable to convert %@ to url", path)
      return
    }

    let resourceKeys : [URLResourceKey] = [.isDirectoryKey, .isMountTriggerKey, .canonicalPathKey, .nameKey, .pathKey, .contentModificationDateKey]
    
    guard let enumerator = FileManager.default.enumerator(at: url.resolvingSymlinksInPath(),
        includingPropertiesForKeys: resourceKeys, options: [.skipsHiddenFiles],
        errorHandler: { (u, e) -> Bool in
          os_log(.error, log: self.logger, "directoryEnumerator error at %@, %@", u.absoluteString, e.localizedDescription)
          return true
        }) else {
          os_log(.error, log: logger, "Cannot list files")
          return
        }

    var count = 0
    var total = 0

    while let file = enumerator.nextObject() as? URL {
      if !file.isDirectory!
      {
        total += 1

        if let dur = await duration(url: file)
        {
          await self.addFile(file: File(url: file, duration: dur), lastPlayed: lastPlayed)
          count += 1
        }
        else { os_log(.info, log: logger, "Unplayable media file: %@", file.path) }
      }
      else
      {
        os_log(.info, log: logger, "Processing directory %@", file.path)
      }
    }

    os_log(.info, log: logger, "Playing %d/%d files from %@", count, total, path)
  }

  nonisolated private func duration(url: URL) async -> Double?
  {
    let key = "durations"
    let defaults = UserDefaults()

    if let value = defaults.dictionary(forKey: key)?[url.path] as? Double { return value }

    do
    {
      let asset = AVURLAsset(url: url)
      guard try await asset.load(.isPlayable) else { return nil }
      let duration = try await asset.load(.duration).seconds

      // Read again after loading, so that entries saved in the meantime are kept
      var dict = defaults.dictionary(forKey: key) ?? [:]
      dict[url.path] = duration
      defaults.set(dict, forKey: key)
      return duration
    }
    catch
    {
      os_log(.info, log: logger, "Unable to load %@: %@", url.path, error.localizedDescription)
      return nil
    }
  }

  private func addFile(file: File, lastPlayed: LastPlayed)
  {
    DispatchQueue.main.async(execute:
    {
      file.index = self.files.count + 1
      self.arrayController.addObject(file)

      if let p = lastPlayed.path
      {
        if p == file.path {
          os_log(.info, log: self.logger, "Playing last played file: %@", file.path)
          let row = self.files.count - 1
          self.playFile(row: row)
        }
        else if !lastPlayed.exists && lastPlayed.index == (self.files.count - 1)
        {
          self.playFile(row: lastPlayed.index)
        }
      }
      else if self.files.count == 1
      {
        self.playFile(row: 0)
      }
    })
  }

  private func storedFile() -> String?
  {
    if let dict = defaults.dictionary(forKey: playingFileKey)
    {
      if let value = dict[path!] as? String { return value }
    }

    return nil
  }

  private func storedIndex() -> Int
  {
    if let dict = defaults.dictionary(forKey: playingIndexKey)
    {
      if let value = dict[path!] as? Int { return value }
    }

    return -1
  }

  private func setPlaying(file: File)
  {
    if var dict = defaults.dictionary(forKey: playingFileKey)
    {
      dict[path!] = file.path
      defaults.set(dict, forKey: playingFileKey)
    }
    else
    {
      defaults.set([path: file.path], forKey: playingFileKey)
    }
  }

  private func setPlayingIndex(row: Int)
  {
    if var dict = defaults.dictionary(forKey: playingIndexKey)
    {
      dict[path!] = row
      defaults.set(dict, forKey: playingIndexKey)
    }
    else
    {
      defaults.set([path: row], forKey: playingIndexKey)
    }
  }

  private func saveRecent(path: String)
  {
    if let saved = defaults.array(forKey: recentKey) as? [String]
    {
      var arr = [String]()
      arr.append(path)
      
      for s in saved
      {
        if path != s { arr.append(s) }
      }
      
      defaults.set(arr, forKey: recentKey)
    }
    else { defaults.set([path], forKey: recentKey)}
  }

  private func createRecentMenu()
  {
    let fm = NSApplication.shared.mainMenu?.item(at: 1)
    //os_log(.debug, log: logger, "Menu item %@", String(describing: fm?.title))
    let rfm = fm?.submenu?.item(at: 1)
    //os_log(.debug, log: logger, "Sub menu %@", String(describing: rfm?.title))

    if let saved = defaults.array(forKey: recentKey) as? [String]
    {
      if let rfmo = rfm
      {
        let menu = NSMenu()
        for s in saved
        {
          menu.addItem(withTitle: s, action: #selector(ViewController.openDocument(sender:)), keyEquivalent: "")
        }
        rfmo.submenu = menu
      }
    }
  }
}
