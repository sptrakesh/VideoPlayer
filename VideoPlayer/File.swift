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
    self.path = url.path
    self.modified = url.modificationDate!
    self.size = url.fileSize
    self.duration = File.parseDuration(duration: duration)
  }

  @objc var path = ""
  @objc var duration = "00:00"
  @objc var modified = Date()
  @objc var size : UInt64 = 0
  @objc var index = 0

  private static func parseDuration(duration: Double) -> String
  {
    let dur = Int64(duration)
    let min = dur / 60
    let sec = dur % 60
    return "\(min):\(sec)"
  }
}
