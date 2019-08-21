//
//  ViewController.swift
//  VideoPlayer
//
//  Created by Rakesh on 19/08/2019.
//  Copyright © 2019 Sans Pareil Technologies. All rights reserved.
//
// http://www.rockhoppertech.com/blog/swift-nstableview-and-nsarraycontroller/

import Cocoa
import AVKit

class ViewController: NSViewController
{

  override func viewDidLoad()
  {
    super.viewDidLoad()

    tableView.sizeLastColumnToFit()
    
    DispatchQueue.global().async { self.listFiles(path:"/Volumes/data/mov/favourites/") }
  }

  override var representedObject: Any?{
    didSet {
    // Update the view, if already loaded.
    }
  }

  @IBOutlet weak var tableView: NSTableView!
  @IBOutlet weak var playerView: AVPlayerView!
  @IBOutlet weak var arrayController: NSArrayController!
  @objc dynamic var files = [File]()
  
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
    
    var filesToAdd = [File]()

    while let file = enumerator.nextObject() as? URL {
      //print(file)
      if !file.isDirectory!
      {
        filesToAdd.append(File(path: file.path, duration: 0, modified: file.modificationDate!, size: file.fileSize))
      }
    }
    
    DispatchQueue.main.async(execute: {
      self.files.append(contentsOf: filesToAdd)
      self.tableView.reloadData()
    })
  }
}

