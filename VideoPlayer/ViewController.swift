//
//  ViewController.swift
//  VideoPlayer
//
//  Created by Rakesh on 19/08/2019.
//  Copyright © 2019 Sans Pareil Technologies. All rights reserved.
//
// http://www.rockhoppertech.com/blog/swift-nstableview-and-nsarraycontroller/
// https://stackoverflow.com/questions/28281045/view-based-nstableview-editing

import Cocoa
import AVKit

class ViewController: NSViewController
{
  deinit {
    removeObservers()
  }

  override func viewDidLoad()
  {
    super.viewDidLoad()

    tableView.sizeLastColumnToFit()

    let path = "/Volumes/data/mov/favourites/"
    self.title = "Video Player: \(path)"
    DispatchQueue.global().async { self.listFiles(path:path) }
  }

  override func viewDidAppear() {
    super.viewDidAppear()
    self.view.window?.title = self.title ?? "Video Player"
  }

  override var representedObject: Any?{
    didSet {
    // Update the view, if already loaded.
    }
  }

  @IBOutlet weak var tabView: NSTabView!
  @IBOutlet weak var tableView: NSTableView!
  @IBOutlet weak var playerView: AVPlayerView!
  @IBOutlet weak var arrayController: NSArrayController!
  @objc dynamic var files = [File]()

  @IBAction func doubleClick(sender: Any)
  {
    let row = tableView.selectedRow
    if row < 0 { return }
    playFile(row: row)
  }

  @IBAction func showInFinder(sender: Any)
  {
    let row = tableView.selectedRow
    if row < 0 { return }

    let file = files[row]
    //NSWorkspace.shared.activateFileViewerSelecting([file.url])
    NSWorkspace.shared.selectFile(file.path, inFileViewerRootedAtPath: "")
  }

  override func observeValue(forKeyPath keyPath: String?,
      of object: Any?, change: [NSKeyValueChangeKey : Any]?,
      context: UnsafeMutableRawPointer?)
  {
    let obj = object as? NSObject
    if obj != self.playerView.player?.currentItem { return }

    NSLog("Notification from player")
    if keyPath != "status" { return }

    let status : AVPlayerItem.Status? = self.playerView.player?.currentItem?.status
    if status == AVPlayerItem.Status.failed { playNext() }
    else { print("Player status \(String(describing: status))") }
  }

  @objc func playerFailed(notification: NSNotification)
  {
    NSLog("Error playing file: %@", files[tableView.selectedRow].path)
    playNext()
  }
  
  @objc func playerPlayedToEnd(notification: NSNotification)
  {
    playNext()
  }

  private func playNext()
  {
    var row = tableView.selectedRow
    if row < files.count - 1 { row += 1 }
    else { row = 0 }
    
    let indexSet = IndexSet(integer: row)
    tableView.selectRowIndexes(indexSet, byExtendingSelection: false)
    playFile(row: row)
  }

  private func addObservers()
  {
    self.playerView.player?.currentItem?.addObserver(self, forKeyPath: "status", options: [], context: nil)
    
    NotificationCenter.default.addObserver(self, selector: #selector(ViewController.playerFailed(notification:)), name: NSNotification.Name.AVPlayerItemFailedToPlayToEndTime, object: self.playerView.player?.currentItem)
    NotificationCenter.default.addObserver(self, selector: #selector(ViewController.playerPlayedToEnd(notification:)), name: NSNotification.Name.AVPlayerItemDidPlayToEndTime, object: self.playerView.player?.currentItem)
  }

  private func removeObservers()
  {
    self.playerView.player?.currentItem?.removeObserver(self, forKeyPath: "status")

    NotificationCenter.default.removeObserver(self)
  }

  private func playFile(row: Int)
  {
    let file = files[row]
    if let player = playerView.player
    {
      let asset = AVAsset(url: file.url)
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
      addObservers()
    }

    playerView.player?.play()
    tabView.selectTabViewItem(at: 1)
  }

  private func listFiles(path: String)
  {
    guard let url = URL(string: "file://localhost\(path)") else {
      print("Unable to convert \(path) to url")
      return
    }

    let resourceKeys : [URLResourceKey] = [.isDirectoryKey, .isMountTriggerKey, .canonicalPathKey, .nameKey, .pathKey, .contentModificationDateKey]
    
    guard let enumerator = FileManager.default.enumerator(at: url.resolvingSymlinksInPath(),
        includingPropertiesForKeys: resourceKeys, options: [.skipsHiddenFiles],
        errorHandler: { (u, e) -> Bool in
          print("directoryEnumerator error at \(u): ", e)
          return true
        }) else {
          print("Cannot list files")
          return
        }

    let defaults = UserDefaults()
    var count = 0
    var total = 0
    while let file = enumerator.nextObject() as? URL {
      if !file.isDirectory!
      {
        total += 1

        if let dur = duration(url: file, defaults: defaults)
        {
          self.addFile(file: File(url: file, duration: dur))
          count += 1
        }
        else { print("Unplayable media file: \(file.path)") }
      }
      else
      {
        print("Processing directory \(file.path)")
      }
    }

    print("Playing \(count)/\(total) files from \(path)")
  }

  private func duration(url: URL, defaults: UserDefaults) -> Double?
  {
    let key = "durations"
    
    guard var dict = defaults.dictionary(forKey: key)
    else
    {
      let asset = AVAsset(url: url)
      if asset.isPlayable
      {
        let duration = asset.duration.seconds
        defaults.set([url.path:duration], forKey: key)
        return duration
      }
      return nil
    }

    guard let value = dict[url.path] as? Double
    else
    {
      let asset = AVAsset(url: url)
      if asset.isPlayable
      {
        let duration = asset.duration.seconds
        dict[url.path] = duration
        defaults.set(dict, forKey: key)
        return duration
      }
      return nil
    }

    return value
  }

  private func addFile(file: File)
  {
    DispatchQueue.main.async(execute: {
      file.index = self.files.count + 1
      self.arrayController.addObject(file)
    })
  }
}

