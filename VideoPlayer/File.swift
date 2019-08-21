//
//  File.swift
//  VideoPlayer
//
//  Created by Rakesh on 20/08/2019.
//  Copyright © 2019 Sans Pareil Technologies. All rights reserved.
//

import Foundation

class File : NSObject
{
  init(url: URL, duration: Double)
  {
    self.url = url
    self.durationValue = duration

    let df = DateFormatter()
    df.dateFormat = "yyyy-MM-dd hh:mm:ss"
    self.modified = df.string(from: url.modificationDate!)
    self.size = url.fileSize
    self.duration = File.parseDuration(duration: duration)
  }

  @objc var path : String
  {
    get { return url.path }
    set(value)
    {
      let fm = FileManager.default
      if fm.fileExists(atPath: value)
      {
        NSLog("File %@ exists", value)
        return
      }

      do
      {
        try fm.moveItem(atPath: url.path, toPath: value)
        url = URL(fileURLWithPath: value)
        print("Updated url \(url.path)")
      }
      catch
      {
        NSLog("Unable to rename file %@", url.path)
      }
    }
  }

  @objc var duration = "00:00"
  @objc var modified = "1970:00:00T00:00:00Z"
  @objc var size : UInt64 = 0
  @objc var index = 0

  var url : URL
  var durationValue = 0.0

  private static func parseDuration(duration: Double) -> String
  {
    var dur = Int64(duration)
    let hr = dur / 3600
    dur -= hr * 3600
    let min = dur / 60
    let sec = dur % 60

    var value = ""
    if hr < 10 { value += "0" }
    value += "\(hr):"

    if min < 10 { value += "0" }
    value += "\(min):"

    if sec < 10 { value += "0" }
    value += "\(sec)"

    return value
  }
}
