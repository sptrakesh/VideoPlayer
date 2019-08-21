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
  init(path: String, duration: Int, modified: Date, size: UInt64)
  {
    self.path = path
    self.duration = duration
    self.modified = modified
    self.size = size
    super.init()
  }

  @objc var path = ""
  @objc var duration = 0
  @objc var modified = Date()
  @objc var size : UInt64 = 0
}
