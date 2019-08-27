//
//  LastPlayed.swift
//  VideoPlayer
//
//  Created by Rakesh on 26/08/2019.
//  Copyright © 2019 Sans Pareil Technologies. All rights reserved.
//

import Foundation

struct LastPlayed
{
  init(path: String?, index: Int)
  {
    self.path = path
    self.index = index
    exists = FileManager.default.fileExists(atPath: path ?? "/___")
  }

  let path : String!
  let index : Int
  let exists : Bool
}
