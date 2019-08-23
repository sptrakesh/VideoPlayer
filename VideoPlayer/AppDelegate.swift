//
//  AppDelegate.swift
//  VideoPlayer
//
//  Created by Rakesh on 19/08/2019.
//  Copyright © 2019 Sans Pareil Technologies. All rights reserved.
//

import Cocoa

@NSApplicationMain
class AppDelegate: NSObject, NSApplicationDelegate {

  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  func applicationDidFinishLaunching(_ aNotification: Notification) {
  }

  func applicationWillTerminate(_ aNotification: Notification) {
    // Insert code here to tear down your application
  }

  @IBAction func openDocument(sender: Any)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      let dialogue = NSOpenPanel()
      dialogue.title = "Choose media directory"
      dialogue.showsResizeIndicator = true
      dialogue.showsHiddenFiles = false
      dialogue.canChooseDirectories = true
      dialogue.canChooseFiles = false
      dialogue.canCreateDirectories = false
      dialogue.allowsMultipleSelection = false
      
      if (dialogue.runModal() == NSApplication.ModalResponse.OK)
      {
        if let result = dialogue.url
        {
          saveRecent(path: result.path)
          vc.openDirectory(directory: result.path)
        }
      }
      else { return }
    }
    else
    {
      NSLog("Unable to get view controller")
    }
  }

  @IBAction func closeDocument(sender: Any)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      vc.closeFile(sender: sender)
    }
  }

  @IBAction func playOrPause(sender: Any?)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      vc.playOrPause(sender: sender)
    }
  }

  @IBAction func previous(sender: Any?)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      vc.playPrevious(sender: sender)
    }
  }

  @IBAction func next(sender: Any?)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      vc.playNext(sender: sender)
    }
  }

  @IBAction func showFile(sender: Any?)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      vc.showInFinder(sender: sender)
    }
  }

  @IBAction func copyFileName(sender: Any?)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      vc.copyFileName(sender: sender)
    }
  }

  @IBAction func deleteFile(sender: Any?)
  {
    if let vc = NSApplication.shared.mainWindow?.contentViewController as? ViewController
    {
      vc.showInFinder(sender: sender)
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

  private let recentKey = "recentDirectories"
  private let defaults = UserDefaults()
}
